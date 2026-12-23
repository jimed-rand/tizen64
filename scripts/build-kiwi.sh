#!/bin/bash
# Interactive & CLI builder for Tizen64 Experimental (KIWI NG inside Podman/Docker)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="${TIZEN64_BUILDER_IMAGE:-tizen64-exp-builder:latest}"

if [ -n "${CONTAINER_ENGINE:-}" ]; then
    ENGINE="$CONTAINER_ENGINE"
elif command -v podman >/dev/null 2>&1; then
    ENGINE=podman
elif command -v docker >/dev/null 2>&1; then
    ENGINE=docker
else
    echo "ERROR: Neither podman nor docker found in PATH." >&2
    exit 1
fi

ensure_image() {
    if ! "$ENGINE" image inspect "$IMAGE_NAME" >/dev/null 2>&1; then
        echo "Builder image '$IMAGE_NAME' not found. Building it first..."
        "$SCRIPT_DIR/build-container.sh"
    fi
}

validate_schemas() {
    ensure_image
    echo "=== Validating KIWI XML schemas ==="
    "$ENGINE" run --rm -v "$ROOT_DIR:/workspace:z" "$IMAGE_NAME" bash -c '
      set -euo pipefail
      for t in rolling m10; do
        echo "--- $t ---"
        python3 -c "
from kiwi.xml_description import XMLDescription
d = XMLDescription(\"/workspace/kiwi/$t/config.xml\")
s = d.load()
print(\"OK:\", s.get_name(), s.get_preferences()[0].get_version())
"
      done
    '
}

build_one() {
    local t="$1"
    local desc="/workspace/kiwi/$t"
    local root_dir="/workspace/out/$t/build/image-root"
    if [ "${SKIP_REPO_VERIFY:-0}" != "1" ] && [ -x "$SCRIPT_DIR/verify-repos.sh" ]; then
        echo "=== Verifying pinned repomd.xml SHA-256 checksums for '$t' ==="
        "$SCRIPT_DIR/verify-repos.sh" "$t"
    fi
    ensure_image
    mkdir -p "$ROOT_DIR/out/$t/build"
    echo "=== Preparing rootfs for track '$t' with $ENGINE ($IMAGE_NAME) ==="
    echo "=== (KIWI stops after chroot/rootfs; bootloader & .qcow2 are handled by finalize-hybrid-image.sh) ==="
    "$ENGINE" run --rm --privileged \
        -v /dev:/dev \
        -v "$ROOT_DIR:/workspace:z" \
        "$IMAGE_NAME" \
        bash -c "set -euo pipefail; kiwi-ng --debug system prepare --description '$desc' --root '$root_dir' --allow-existing-root"
    echo "=== Rootfs ready: $ROOT_DIR/out/$t/build/image-root ==="
    echo "=== Next: run $SCRIPT_DIR/scan-smack.sh $ROOT_DIR/out/$t/build/image-root ==="
}

create_from_root() {
    local t="$1"
    local root_dir="/workspace/out/$t/build/image-root"
    local out="/workspace/out/$t"
    if [ ! -d "$ROOT_DIR/out/$t/build/image-root" ]; then
        echo "ERROR: Existing rootfs not found at $ROOT_DIR/out/$t/build/image-root" >&2
        exit 1
    fi
    ensure_image
    echo "=== Creating disk image for '$t' from existing image-root (skipping download) ==="
    "$ENGINE" run -i --rm --privileged \
        -v /dev:/dev \
        -v "$ROOT_DIR:/workspace:z" \
        "$IMAGE_NAME" \
        bash -s "$root_dir" "$out" <<'CREATEEOF'
set -euo pipefail
root_dir="$1"
out="$2"
if [ -d /usr/share/grub2 ]; then
    mkdir -p "$root_dir/usr/share/grub2"
    [ -f "$root_dir/usr/share/grub2/unicode.pf2" ] || cp -a /usr/share/grub2/unicode.pf2 "$root_dir/usr/share/grub2/"
    [ -d "$root_dir/usr/share/grub2/x86_64-efi" ] || cp -a /usr/share/grub2/x86_64-efi "$root_dir/usr/share/grub2/"
    [ -d "$root_dir/usr/share/grub2/i386-pc" ] || [ ! -d /usr/share/grub2/i386-pc ] || cp -a /usr/share/grub2/i386-pc "$root_dir/usr/share/grub2/"
fi
STUB_MKCONFIG=""
STUB_BOOTCTL=""
cleanup_stub() {
    [ -n "$STUB_MKCONFIG" ] && rm -f "$STUB_MKCONFIG" || true
    if [ -n "$STUB_BOOTCTL" ] && [ -f "$STUB_BOOTCTL.orig" ]; then
        mv "$STUB_BOOTCTL.orig" "$STUB_BOOTCTL"
    fi
}
trap cleanup_stub EXIT
if [ ! -x "$root_dir/usr/sbin/grub2-mkconfig" ] && [ ! -x "$root_dir/usr/sbin/grub-mkconfig" ] && [ ! -x "$root_dir/usr/bin/grub2-mkconfig" ] && [ ! -x "$root_dir/usr/bin/grub-mkconfig" ]; then
    # Tizen rootfs omits grub2-mkconfig; finalize-hybrid-image.sh writes the real grub.cfg and runs grub2-install.
    mkdir -p "$root_dir/usr/sbin"
    STUB_MKCONFIG="$root_dir/usr/sbin/grub2-mkconfig"
    cat > "$STUB_MKCONFIG" <<'STUB'
#!/bin/sh
out=""
while [ $# -gt 0 ]; do
    if [ "$1" = "-o" ] && [ $# -ge 2 ]; then
        out="$2"
        shift 2
    else
        shift
    fi
done
if [ -n "$out" ]; then
    mkdir -p "$(dirname "$out")"
    echo "# placeholder replaced by finalize-hybrid-image.sh" > "$out"
fi
exit 0
STUB
    chmod 0755 "$STUB_MKCONFIG"
fi
if [ -x "$root_dir/usr/bin/bootctl" ] && ! chroot "$root_dir" /usr/bin/bootctl --help 2>&1 | grep -q -- '--entry-token'; then
    # Older Tizen bootctl lacks --entry-token passed by newer kiwi-ng; wrap it and restore after create.
    mv "$root_dir/usr/bin/bootctl" "$root_dir/usr/bin/bootctl.orig"
    STUB_BOOTCTL="$root_dir/usr/bin/bootctl"
    cat > "$STUB_BOOTCTL" <<'BOOTCTL'
#!/bin/sh
set -- $(
    skip=0
    for a in "$@"; do
        if [ "$skip" -eq 1 ]; then
            skip=0
            continue
        fi
        if [ "$a" = "--entry-token" ]; then
            skip=1
            continue
        fi
        printf '%s\n' "$a"
    done
)
/usr/bin/bootctl.orig "$@" || true
exit 0
BOOTCTL
    chmod 0755 "$STUB_BOOTCTL"
fi
kiwi-ng --debug system create --root "$root_dir" --target-dir "$out"
CREATEEOF
    echo "=== Run $SCRIPT_DIR/finalize-hybrid-image.sh $t to finalize QEMU/KVM .qcow2 ==="
}

boot_track() {
    local t="$1"
    local qcow2
    local mode="--uefi"
    [ "$t" = "m10" ] && mode="--bios"
    qcow2="$(find "$ROOT_DIR/out/$t" -maxdepth 1 -name '*.qcow2' 2>/dev/null | head -n1 || true)"
    if [ -z "$qcow2" ]; then
        echo "ERROR: No .qcow2 found in $ROOT_DIR/out/$t. Build track '$t' first." >&2
        exit 1
    fi
    "$SCRIPT_DIR/run-qemu.sh" "$mode" "$qcow2"
}

show_menu() {
    echo ""
    echo "============================================================"
    echo "  Tizen64 Experimental — Pure Tizen Build Menu ($ENGINE)"
    echo "============================================================"
    echo "  1) Build Tizen Rolling Snapshot   (kernel 6.18, qcow2)"
    echo "  2) Build Tizen 10.0 Milestone     (kernel 4.4,  qcow2)"
    echo "  3) Build BOTH tracks              (rolling + m10)"
    echo "  4) Rebuild OCI builder container  ($IMAGE_NAME)"
    echo "  5) Validate KIWI XML schemas      (rolling + m10)"
    echo "  6) Boot Rolling .qcow2 in QEMU/KVM (OVMF UEFI)"
    echo "  7) Boot M10 .qcow2 in QEMU/KVM     (Legacy BIOS)"
    echo "  8) Create Rolling image from existing rootfs (skip download)"
    echo "  9) Create M10 image from existing rootfs     (skip download)"
    echo "  q) Quit"
    echo "============================================================"
    read -r -p "Select option [1-9, q]: " choice
    echo ""
    case "$choice" in
        1) build_one rolling ;;
        2) build_one m10 ;;
        3) build_one rolling; build_one m10 ;;
        4) "$SCRIPT_DIR/build-container.sh" ;;
        5) validate_schemas ;;
        6) boot_track rolling ;;
        7) boot_track m10 ;;
        8) create_from_root rolling ;;
        9) create_from_root m10 ;;
        q|Q) echo "Bye."; exit 0 ;;
        *) echo "Invalid choice: '$choice'" >&2; exit 1 ;;
    esac
}

if [ $# -eq 0 ]; then
    show_menu
else
    case "$1" in
        rolling|m10)
            build_one "$1"
            ;;
        both)
            build_one rolling
            build_one m10
            ;;
        create-rolling)
            create_from_root rolling
            ;;
        create-m10)
            create_from_root m10
            ;;
        container)
            "$SCRIPT_DIR/build-container.sh"
            ;;
        validate)
            validate_schemas
            ;;
        boot-rolling)
            boot_track rolling
            ;;
        boot-m10)
            boot_track m10
            ;;
        *)
            echo "Usage: $0 [rolling|m10|both|create-rolling|create-m10|container|validate|boot-rolling|boot-m10]" >&2
            echo "Run with no arguments for the interactive menu." >&2
            exit 1
            ;;
    esac
fi
