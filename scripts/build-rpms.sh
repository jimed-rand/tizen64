#!/bin/bash
# Phase 2 RPM builder for Tizen64 (runs inside tizen64-rpmbuild OCI container, or local rpmbuild with --host).
# Usage:
#   ./scripts/build-rpms.sh container
#   ./scripts/build-rpms.sh [compat|nano|linux-firmware|kernel|all]
#   ./scripts/build-rpms.sh --host [compat|nano|linux-firmware|kernel|all]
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
    local engine
    engine="$(pick_engine)"
    echo "=== Building $RPM_IMAGE with $engine (Dockerfile.rpmbuild) ==="
    "$engine" build -f "$ROOT_DIR/Dockerfile.rpmbuild" -t "$RPM_IMAGE" "$ROOT_DIR"
    echo "Done: $RPM_IMAGE"
}

ensure_container() {
    local engine
    engine="$(pick_engine)"
    if ! "$engine" image inspect "$RPM_IMAGE" >/dev/null 2>&1; then
        build_container
    fi
}

run_rpmbuild_compat() {
    local topdir="$1"
    local src_stage="$topdir/SOURCES/tizen-gnu-linux-compat-1.0.0"
    local tarball="$topdir/SOURCES/tizen-gnu-linux-compat-1.0.0.tar.gz"
    local spec="$ROOT_DIR/packaging/rpm/tizen-gnu-linux-compat/tizen-gnu-linux-compat.spec"

    echo "=== Packaging overlay/tizen-gnu-linux -> tizen-gnu-linux-compat RPM ==="
    rm -rf "$src_stage" "$tarball"
    mkdir -p "$topdir"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS} "$src_stage"
    cp -a "$ROOT_DIR/overlay/tizen-gnu-linux/." "$src_stage/"
    tar -C "$topdir/SOURCES" -czf "$tarball" "tizen-gnu-linux-compat-1.0.0"
    rpmbuild --define "_topdir $topdir" -ba "$spec"
    mkdir -p "$OUT_DIR"
    find "$topdir/RPMS" "$topdir/SRPMS" -name '*.rpm' -exec cp -f {} "$OUT_DIR/" \;
    ls -lh "$OUT_DIR"/tizen-gnu-linux-compat-*.rpm
}

run_rpmbuild_spec() {
    local pkg="$1"
    local spec="$ROOT_DIR/packaging/rpm/$pkg/$pkg.spec"
    if [ ! -f "$spec" ]; then
        echo "ERROR: Spec not found: $spec" >&2
        exit 1
    fi
    local engine
    engine="$(pick_engine)"
    ensure_container
    mkdir -p "$TRACK_OUT"
    echo "=== Building RPM '$pkg' (track=$TRACK) inside $RPM_IMAGE ($engine) ==="
    "$engine" run -i --rm \
        -v "$ROOT_DIR:/workspace:z" \
        "$RPM_IMAGE" \
        bash -s "$pkg" "$TRACK" "$(id -u)" "$(id -g)" <<'EOF'
set -euo pipefail
PKG="$1"
TRACK="$2"
HOST_UID="$3"
HOST_GID="$4"
TOPDIR="/root/rpmbuild"
SPEC="/workspace/packaging/rpm/$PKG/$PKG.spec"
OUT="/workspace/out/rpms/$TRACK"
mkdir -p "$TOPDIR"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS} "$OUT"

if [ "$PKG" = "tizen-gnu-linux-compat" ]; then
    STAGE="$TOPDIR/SOURCES/tizen-gnu-linux-compat-1.0.0"
    rm -rf "$STAGE" "$TOPDIR/SOURCES/tizen-gnu-linux-compat-1.0.0.tar.gz"
    mkdir -p "$STAGE"
    cp -a /workspace/overlay/tizen-gnu-linux/. "$STAGE/"
    tar -C "$TOPDIR/SOURCES" -czf "$TOPDIR/SOURCES/tizen-gnu-linux-compat-1.0.0.tar.gz" "tizen-gnu-linux-compat-1.0.0"
elif [ -d "/workspace/packaging/rpm/$PKG/sources" ]; then
    cp -a "/workspace/packaging/rpm/$PKG/sources/." "$TOPDIR/SOURCES/"
fi

# Fetch upstream Source0 automatically if spec declares an https URL and file is missing
spectool_url="$(awk '/^Source0:[[:space:]]*https:\/\//{print $2; exit}' "$SPEC" || true)"
if [ -n "$spectool_url" ]; then
    src_ver="$(awk '/^Version:/{print $2; exit}' "$SPEC")"
    src_name="$(awk '/^Name:/{print $2; exit}' "$SPEC")"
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
            echo "Download attempt $attempt failed (SourceForge mirrors can be flaky); retrying..." >&2
            sleep 3
        done
        [ "$ok" -eq 1 ] || { echo "ERROR: could not download $resolved" >&2; exit 1; }
    fi
fi

# Install previously built sibling RPMs inside the container so stacked Wave 2B deps resolve.
if ls "$OUT"/*.rpm >/dev/null 2>&1; then
    for dep in "$OUT"/*.rpm; do
        case "$(basename "$dep")" in
            *.src.rpm) continue ;;
        esac
        rpm -Uvh --nodeps --replacepkgs "$dep" >/dev/null 2>&1 || true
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
chown "$HOST_UID:$HOST_GID" "$OUT"/*.rpm 2>/dev/null || true
chmod 0644 "$OUT"/*.rpm 2>/dev/null || true
EOF
    ls -lh "$TRACK_OUT"/*.rpm
}

case "$TARGET" in
    container)
        build_container
        ;;
    compat)
        if [ "$HOST_MODE" -eq 1 ]; then
            run_rpmbuild_compat "${TMPDIR:-/tmp}/tizen64-rpmbuild"
        else
            run_rpmbuild_spec "tizen-gnu-linux-compat"
        fi
        ;;
    nano|linux-firmware|kernel-tizen64|fastfetch|htop|micro|git|wget|tmux|screen|tree|pciutils|gptfdisk|ncdu|traceroute|xfsprogs|snapper|libndp|jansson|libmbim|libqmi|ModemManager|NetworkManager|grub2|dracut|appstream|ostree|xdg-dbus-proxy|flatpak|qemu-guest-agent|open-vm-tools|virtualbox-guest-additions)
        if [ "$HOST_MODE" -eq 1 ]; then
            echo "ERROR: --host is only supported for 'compat'; use container mode for $TARGET." >&2
            exit 1
        fi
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
        echo "Usage: $0 [--host] [--track common|rolling|m10] [container|compat|linux-firmware|kernel|nano|htop|fastfetch|micro|git|wget|tmux|screen|tree|pciutils|gptfdisk|ncdu|traceroute|xfsprogs|snapper|libndp|jansson|libmbim|libqmi|ModemManager|NetworkManager|grub2|dracut|appstream|ostree|xdg-dbus-proxy|flatpak|qemu-guest-agent|open-vm-tools|virtualbox-guest-additions|common|cli|wave2b|flatpak-stack|vm-agents|all]" >&2
        exit 1
        ;;
esac
