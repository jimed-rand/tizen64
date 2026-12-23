#!/bin/bash
# Boot a Tizen64 Experimental .qcow2 image in QEMU/KVM (Hybrid: UEFI or BIOS, Windowed or Headless)
set -euo pipefail

MODE="uefi"
DISPLAY_MODE="gui"
IMAGE=""
for arg in "$@"; do
    case "$arg" in
        --uefi) MODE="uefi" ;;
        --bios) MODE="bios" ;;
        --gui|--window) DISPLAY_MODE="gui" ;;
        --headless|--nographic) DISPLAY_MODE="headless" ;;
        *) IMAGE="$arg" ;;
    esac
done

if [ -z "$IMAGE" ] || [ ! -f "$IMAGE" ]; then
    echo "Usage: $0 [--uefi|--bios] [--gui|--headless] /path/to/tizen64-exp-*.qcow2" >&2
    exit 1
fi

COMMON_ARGS=(
    -enable-kvm
    -machine q35
    -cpu host
    -m 4096
    -smp 2
    -drive "file=$IMAGE,format=qcow2,if=virtio"
    -netdev user,id=net0,hostfwd=tcp::2222-:22
    -device virtio-net-pci,netdev=net0
    -device virtio-vga
    -audiodev none,id=snd0
    -device ich9-intel-hda
    -device hda-duplex,audiodev=snd0
)

if [ "$DISPLAY_MODE" = "gui" ]; then
    COMMON_ARGS+=(-display gtk -serial file:/tmp/tizen64-serial.log)
    echo "Display: GTK window (serial log -> /tmp/tizen64-serial.log)"
else
    COMMON_ARGS+=(-nographic -serial mon:stdio)
    echo "Display: Headless serial console"
fi

if [ "$MODE" = "uefi" ]; then
    OVMF_CODE="/usr/share/qemu/ovmf-x86_64-4m-code.bin"
    OVMF_VARS_SRC="/usr/share/qemu/ovmf-x86_64-4m-vars.bin"
    OVMF_VARS_TMP="/tmp/tizen64-ovmf-vars-$(basename "$IMAGE").bin"
    [ -f "$OVMF_VARS_TMP" ] || cp "$OVMF_VARS_SRC" "$OVMF_VARS_TMP"
    echo "Booting $IMAGE in UEFI (OVMF) mode..."
    exec qemu-system-x86_64 \
        -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
        -drive "if=pflash,format=raw,file=$OVMF_VARS_TMP" \
        "${COMMON_ARGS[@]}"
else
    echo "Booting $IMAGE in legacy BIOS mode (hybrid bios_grub)..."
    exec qemu-system-x86_64 "${COMMON_ARGS[@]}"
fi
