#!/bin/bash
# Build a bare-metal hybrid BIOS+UEFI Live ISO (no installer) for Tizen64 testing.
# Packs out/<track>/build/image-root into SquashFS + kernel-tizen64 + GRUB2 hybrid ISO.
# Usage:
#   ./scripts/build-live-iso.sh [rolling|m10]
set -euo pipefail

TRACK="${1:-rolling}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="${TIZEN64_BUILDER_IMAGE:-tizen64-exp-builder:latest}"
ROOTFS="$ROOT_DIR/out/$TRACK/build/image-root"
DATE_STAMP="$(date -u +%Y%m%d)"
ISO_NAME="tizen64-${TRACK}-live-${DATE_STAMP}.iso"

case "$TRACK" in
    rolling|m10) ;;
    *)
        echo "Usage: $0 [rolling|m10]" >&2
        exit 1
        ;;
esac

if [ ! -d "$ROOTFS" ]; then
    echo "ERROR: Rootfs not found at $ROOTFS. Run ./scripts/build-kiwi.sh $TRACK first." >&2
    exit 1
fi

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

echo "=== Building bare-metal Live ISO ($TRACK, no installer): $ISO_NAME ==="
mkdir -p "$ROOT_DIR/out/$TRACK/live"

"$ENGINE" run -i --rm \
    -v "$ROOT_DIR:/workspace:z" \
    "$IMAGE_NAME" \
    bash -s "$TRACK" "$ISO_NAME" "$(id -u)" "$(id -g)" <<'EOF'
set -euo pipefail
TRACK="$1"
ISO_NAME="$2"
HOST_UID="$3"
HOST_GID="$4"
ROOTFS="/workspace/out/$TRACK/build/image-root"
STAGE="/tmp/tizen64-live-iso"
OUT_ISO="/workspace/out/$TRACK/live/$ISO_NAME"

rm -rf "$STAGE"
mkdir -p "$STAGE/live" "$STAGE/boot/grub"

# Verify squashfs-tools and xorriso/mtools exist on builder host
for tool in mksquashfs grub2-mkrescue xorriso; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Missing host tool '$tool' in builder image." >&2
        exit 1
    fi
done

KERNEL="$(ls -1 "$ROOTFS/boot"/vmlinuz-*-tizen64 "$ROOTFS/boot"/bzImage* "$ROOTFS/boot"/vmlinuz* 2>/dev/null | head -n1 || true)"
if [ -z "$KERNEL" ]; then
    echo "ERROR: No kernel found in $ROOTFS/boot/" >&2
    exit 1
fi
cp -L "$KERNEL" "$STAGE/live/vmlinuz"

INITRD="$(ls -1 "$ROOTFS/boot"/initramfs* "$ROOTFS/boot"/initrd* 2>/dev/null | grep -v '/initrd$' | head -n1 || true)"
INITRD_LINE=""
if [ -n "$INITRD" ] && [ "$(stat -c%s "$INITRD")" -gt 1024 ]; then
    cp -L "$INITRD" "$STAGE/live/initrd.img"
    INITRD_LINE="    initrd /live/initrd.img"
fi

echo "--- Packing SquashFS rootfs (zstd) ---"
mksquashfs "$ROOTFS" "$STAGE/live/filesystem.squashfs" \
    -comp zstd -noappend \
    -e boot/grub2 boot/grub var/cache/zypp

cat > "$STAGE/boot/grub/grub.cfg" <<CFG
set timeout=5
set default=0
serial --unit=0 --speed=115200
terminal_input console serial
terminal_output console serial

menuentry "Tizen64 Live (${TRACK}) — Bare-Metal Test (No Installer)" {
    linux /live/vmlinuz boot=live rd.live.image root=live:LABEL=TIZEN64_LIVE ro console=tty0 console=ttyS0,115200n8 ibt=off audit=0
${INITRD_LINE}
}

menuentry "Tizen64 Live (${TRACK}) — Copy to RAM" {
    linux /live/vmlinuz boot=live rd.live.image rd.live.ram=1 root=live:LABEL=TIZEN64_LIVE ro console=tty0 console=ttyS0,115200n8 ibt=off audit=0
${INITRD_LINE}
}
CFG

echo "--- Generating hybrid BIOS+UEFI ISO ---"
grub2-mkrescue -o "$OUT_ISO" "$STAGE" -- -volid "TIZEN64_LIVE"
chown "$HOST_UID:$HOST_GID" "$OUT_ISO" 2>/dev/null || true
chmod 0644 "$OUT_ISO" 2>/dev/null || true
(cd "$(dirname "$OUT_ISO")" && sha256sum "$ISO_NAME" > "${ISO_NAME}.sha256")
chown "$HOST_UID:$HOST_GID" "${OUT_ISO}.sha256" 2>/dev/null || true
ls -lh "$OUT_ISO" "${OUT_ISO}.sha256"
rm -rf "$STAGE"
EOF
echo "=== Live ISO ready: $ROOT_DIR/out/$TRACK/live/$ISO_NAME ==="
