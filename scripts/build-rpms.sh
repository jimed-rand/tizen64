#!/bin/bash
# Phase 2 RPM builder for Tizen64 (runs inside tizen64-rpmbuild OCI container, or local rpmbuild with --host).
# Usage:
#   ./scripts/build-rpms.sh container
#   ./scripts/build-rpms.sh [--host] [--track common|rolling|m10] <target>
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
RPM_IMAGE="${TIZEN64_RPMBUILD_IMAGE:-tizen64-rpmbuild:latest}"
OUT_DIR="$ROOT_DIR/out/rpms"
HOST_MODE=0
TRACK="common"

while [ $# -gt 0 ]; do
    case "$1" in
        --host) HOST_MODE=1; shift ;;
        --track) TRACK="$2"; shift 2 ;;
        *) break ;;
    esac
done

TARGET="${1:-compat}"
TRACK_OUT="$OUT_DIR/$TRACK"

pick_engine() {
    if [ -n "${CONTAINER_ENGINE:-}" ]; then
        echo "$CONTAINER_ENGINE"
    elif command -v podman >/dev/null 2>&1; then
        echo "podman"
    elif command -v docker >/dev/null 2>&1; then
        echo "docker"
    else
        echo "ERROR: Neither podman nor docker found in PATH." >&2
        exit 1
    fi
}

build_container() {
    local engine base_image tmp_ctr pkg_list
    engine="$(pick_engine)"
    base_image="${TIZEN64_BASE_IMAGE:-registry.opensuse.org/opensuse/distrobox-packaging:latest}"
    tmp_ctr="tizen64-rpmbuild-init-$$"
    pkg_list="$ROOT_DIR/installed-packages-table.txt"
    echo "=== Building $RPM_IMAGE from $base_image with $engine ==="
    "$engine" pull "$base_image"
    "$engine" rm -f "$tmp_ctr" >/dev/null 2>&1 || true
    "$engine" run --name "$tmp_ctr" -v "$pkg_list:/tmp/installed-packages-table.txt:ro" "$base_image" /bin/bash -euxo pipefail -c '
        zypper --non-interactive --gpg-auto-import-keys refresh
        # Always install core rpmbuild toolchain first (fail fast if repos are broken).
        # Remove libressl-devel if preinstalled, as it conflicts with libopenssl-devel (ssl-devel).
        zypper --non-interactive remove libressl-devel || true
        zypper --non-interactive install --allow-downgrade --no-recommends \
            rpm-build rpmdevtools rpmlint pkgconf-pkg-config gcc gcc-c++ make cmake meson ninja curl tar gzip xz zstd \
            libopenssl-devel libevent-devel libinih-devel liburcu-devel go flex dwarves zlib-devel libjson-c-devel gpgme-devel boost-devel \
            libblkid-devel libbz2-devel libpsl-devel libzstd-devel ncurses-devel popt-devel \
            binutils bubblewrap fdupes gettext-tools glibc-devel patch perl systemd-rpm-macros
        # Install remaining packages from installed-packages-table.txt, skipping any unavailable names.
        mapfile -t pkgs < <(awk -F"|" "/^i\\+[[:space:]]*\\|/ {gsub(/^[[:space:]]+|[[:space:]]+$/, \"\", \$2); if (\$2 != \"\") print \$2}" /tmp/installed-packages-table.txt)
        echo "Installing ${#pkgs[@]} packages from installed-packages-table.txt..."
        if ! zypper --non-interactive install --allow-downgrade --no-recommends "${pkgs[@]}"; then
            echo "Batch install had unavailable/conflicting packages; installing individually..."
            for p in "${pkgs[@]}"; do
                zypper --non-interactive install --allow-downgrade --no-recommends "$p" || echo "WARN: skipped $p"
            done
        fi
        mkdir -p /root/rpmbuild/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}
        zypper clean --all
    '
    "$engine" commit \
        --change 'ENV RPMBUILD_TOPDIR=/root/rpmbuild' \
        "$tmp_ctr" "$RPM_IMAGE"
    "$engine" rm -f "$tmp_ctr" >/dev/null 2>&1 || true
    echo "Done: $RPM_IMAGE"
}

ensure_container() {
    local engine
    engine="$(pick_engine)"
    if ! "$engine" image inspect "$RPM_IMAGE" >/dev/null 2>&1; then
        build_container
    fi
}

# Shared build script executed either inside tizen64-rpmbuild container or directly with --host.
run_build_script() {
    cat <<'EOF'
set -euo pipefail
PKG="$1"
TRACK="$2"
HOST_UID="$3"
HOST_GID="$4"
WORKSPACE="$5"
TOPDIR="$6"
IS_HOST="$7"

SPEC="$WORKSPACE/packaging/rpm/$PKG/$PKG.spec"
OUT="$WORKSPACE/out/rpms/$TRACK"
mkdir -p "$TOPDIR"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS} "$OUT"
rm -rf "$TOPDIR/RPMS"/* "$TOPDIR/SRPMS"/*

if [ "$PKG" = "tizen-gnu-linux-compat" ]; then
    STAGE="$TOPDIR/SOURCES/tizen-gnu-linux-compat-1.0.0"
    rm -rf "$STAGE" "$TOPDIR/SOURCES/tizen-gnu-linux-compat-1.0.0.tar.gz"
    mkdir -p "$STAGE"
    cp -a "$WORKSPACE/overlay/tizen-gnu-linux/." "$STAGE/"
    tar -C "$TOPDIR/SOURCES" -czf "$TOPDIR/SOURCES/tizen-gnu-linux-compat-1.0.0.tar.gz" "tizen-gnu-linux-compat-1.0.0"
else
    if [ -d "$WORKSPACE/packaging/rpm/$PKG/sources" ]; then
        cp -a "$WORKSPACE/packaging/rpm/$PKG/sources/." "$TOPDIR/SOURCES/"
    fi
    for sidecar in "$WORKSPACE/packaging/rpm/$PKG"/*; do
        [ -f "$sidecar" ] || continue
        case "$(basename "$sidecar")" in
            "$PKG.spec") continue ;;
        esac
        cp -f "$sidecar" "$TOPDIR/SOURCES/"
    done
fi

# Resolve Version/Name (falling back to rpmspec when spec uses macros like %{?systemd_version}).
src_ver="$(awk '/^Version:/{print $2; exit}' "$SPEC")"
src_name="$(awk '/^Name:/{print $2; exit}' "$SPEC")"
case "$src_ver" in
    *%*) src_ver="$(rpmspec -D "_sourcedir $TOPDIR/SOURCES" -q --qf '%{version}\n' "$SPEC" 2>/dev/null | head -n1)" ;;
esac
case "$src_name" in
    *%*) src_name="$(rpmspec -D "_sourcedir $TOPDIR/SOURCES" -q --qf '%{name}\n' "$SPEC" 2>/dev/null | head -n1)" ;;
esac

# Fetch upstream Source/Source0/Source1... URLs automatically if file is missing.
awk '/^Source[0-9]*:[[:space:]]*https?:\/\//{print $2}' "$SPEC" | while IFS= read -r spectool_url; do
    [ -n "$spectool_url" ] || continue
    resolved="${spectool_url//%\{version\}/$src_ver}"
    resolved="${resolved//%\{name\}/$src_name}"
    base="$(basename "$resolved")"
    if [ ! -f "$TOPDIR/SOURCES/$base" ]; then
        echo "Downloading $resolved -> $TOPDIR/SOURCES/$base"
        ok=0
        for attempt in 1 2 3 4 5 6; do
            if curl -fSL --retry 3 --retry-delay 2 --retry-connrefused "$resolved" -o "$TOPDIR/SOURCES/$base"; then
                ok=1; break
            fi
            echo "Download attempt $attempt failed; retrying..." >&2
            sleep 3
        done
        [ "$ok" -eq 1 ] || { echo "ERROR: could not download $resolved" >&2; exit 1; }
    fi
done

# Install only stacked sibling library/-devel RPMs needed by downstream builds.
# Never overwrite the builder OS's own rpm, systemd, udev, grub2, dracut, kernel, or firmware.
rpm_install() {
    if [ "$(id -u)" -eq 0 ]; then
        rpm -Uvh --nodeps --replacepkgs "$@" >/dev/null 2>&1 || true
    elif command -v sudo >/dev/null 2>&1; then
        sudo rpm -Uvh --nodeps --replacepkgs "$@" >/dev/null 2>&1 || true
    else
        echo "WARNING: Not root and sudo unavailable; skipping install of $*" >&2
    fi
}

if ls "$OUT"/*.rpm >/dev/null 2>&1; then
    for dep in "$OUT"/*.rpm; do
        dep_base="$(basename "$dep")"
        case "$dep_base" in
            *.src.rpm) continue ;;
            libndp-*|jansson-*|libmbim-*|libqmi-*|ModemManager-*|appstream-*|ostree-*|xdg-dbus-proxy-*|libzypp-*) ;;
            *) continue ;;
        esac
        nevra="$(rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}' "$dep" 2>/dev/null || true)"
        if [ "$IS_HOST" -eq 1 ] && [ -n "$nevra" ] && rpm -q "$nevra" >/dev/null 2>&1; then
            continue
        fi
        rpm_install "$dep"
    done
fi

# Tag per-track binary RPMs with dist suffix when building for rolling/m10.
DIST_TAG=""
case "$TRACK" in
    rolling) DIST_TAG=".tizen64.rolling" ;;
    m10)     DIST_TAG=".tizen64.m10" ;;
esac
rpmbuild --define "_topdir $TOPDIR" --define "_unpackaged_files_terminate_build 0" ${DIST_TAG:+--define "dist $DIST_TAG"} -ba "$SPEC"
find "$TOPDIR/RPMS" "$TOPDIR/SRPMS" -name '*.rpm' -exec cp -f {} "$OUT/" \;
if [ "$(id -u)" -eq 0 ]; then
    chown "$HOST_UID:$HOST_GID" "$OUT"/*.rpm 2>/dev/null || true
fi
chmod 0644 "$OUT"/*.rpm 2>/dev/null || true
EOF
}

run_rpmbuild_spec() {
    local pkg="$1"
    local spec="$ROOT_DIR/packaging/rpm/$pkg/$pkg.spec"
    if [ ! -f "$spec" ]; then
        echo "ERROR: Spec not found: $spec" >&2
        exit 1
    fi
    mkdir -p "$TRACK_OUT"
    if [ "$HOST_MODE" -eq 1 ]; then
        local host_topdir="${RPMBUILD_TOPDIR:-$HOME/rpmbuild}"
        echo "=== Building RPM '$pkg' (track=$TRACK) on host ($host_topdir) ==="
        run_build_script | bash -s "$pkg" "$TRACK" "$(id -u)" "$(id -g)" "$ROOT_DIR" "$host_topdir" "1"
    else
        local engine
        engine="$(pick_engine)"
        ensure_container
        echo "=== Building RPM '$pkg' (track=$TRACK) inside $RPM_IMAGE ($engine) ==="
        run_build_script | "$engine" run -i --rm \
            -v "$ROOT_DIR:/workspace:z" \
            "$RPM_IMAGE" \
            bash -s "$pkg" "$TRACK" "$(id -u)" "$(id -g)" "/workspace" "/root/rpmbuild" "0"
    fi
    ls -lh "$TRACK_OUT"/*.rpm
}

case "$TARGET" in
    container)
        build_container
        ;;
    compat)
        run_rpmbuild_spec "tizen-gnu-linux-compat"
        ;;
    nano|linux-firmware|kernel-tizen64|fastfetch|htop|micro|git|wget|tmux|screen|tree|pciutils|gptfdisk|ncdu|traceroute|xfsprogs|snapper|libndp|jansson|libmbim|libqmi|ModemManager|NetworkManager|grub2|dracut|appstream|ostree|xdg-dbus-proxy|flatpak|qemu-guest-agent|open-vm-tools|virtualbox-guest-additions|rpm|libzypp|zypper|systemd)
        run_rpmbuild_spec "$TARGET"
        ;;
    kernel)
        run_rpmbuild_spec "kernel-tizen64"
        ;;
    cli)
        for p in nano htop fastfetch micro git wget tmux screen tree pciutils gptfdisk ncdu traceroute xfsprogs snapper; do
            run_rpmbuild_spec "$p"
        done
        ;;
    wave2b)
        for p in libndp jansson libmbim libqmi ModemManager NetworkManager grub2 dracut; do
            run_rpmbuild_spec "$p"
        done
        ;;
    flatpak-stack)
        for p in appstream ostree xdg-dbus-proxy flatpak; do
            run_rpmbuild_spec "$p"
        done
        ;;
    vm-agents)
        for p in qemu-guest-agent open-vm-tools virtualbox-guest-additions; do
            run_rpmbuild_spec "$p"
        done
        ;;
    wave2c)
        for p in rpm libzypp zypper systemd; do
            run_rpmbuild_spec "$p"
        done
        ;;
    common)
        for p in tizen-gnu-linux-compat linux-firmware kernel-tizen64; do
            run_rpmbuild_spec "$p"
        done
        ;;
    all)
        for p in tizen-gnu-linux-compat linux-firmware kernel-tizen64 nano htop fastfetch micro git wget tmux screen tree pciutils gptfdisk ncdu traceroute xfsprogs snapper libndp jansson libmbim libqmi ModemManager NetworkManager grub2 dracut appstream ostree xdg-dbus-proxy flatpak qemu-guest-agent open-vm-tools virtualbox-guest-additions; do
            run_rpmbuild_spec "$p"
        done
        ;;
    *)
        echo "Usage: $0 [--host] [--track common|rolling|m10] [container|compat|linux-firmware|kernel|nano|htop|fastfetch|micro|git|wget|tmux|screen|tree|pciutils|gptfdisk|ncdu|traceroute|xfsprogs|snapper|libndp|jansson|libmbim|libqmi|ModemManager|NetworkManager|grub2|dracut|appstream|ostree|xdg-dbus-proxy|flatpak|qemu-guest-agent|open-vm-tools|virtualbox-guest-additions|rpm|libzypp|zypper|systemd|common|cli|wave2b|wave2c|flatpak-stack|vm-agents|all]" >&2
        exit 1
        ;;
esac
