#!/bin/bash
# Export a finalized Tizen64 .qcow2 image to modern VMware (.vmdk + .vmx)
# and VirtualBox (.vdi + .vbox create script) formats. No floppy devices.
# Usage:
#   ./scripts/export-vm-images.sh [rolling|m10] [vmware|vbox|all]
set -euo pipefail

TRACK="${1:-rolling}"
FORMAT="${2:-all}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="$ROOT_DIR/out/$TRACK"

case "$TRACK" in
    rolling|m10) ;;
    *)
        echo "Usage: $0 [rolling|m10] [vmware|vbox|all]" >&2
        exit 1
        ;;
esac

QCOW2="$(find "$OUT_DIR" -maxdepth 1 -name '*.qcow2' | head -n1 || true)"
if [ -z "$QCOW2" ]; then
    echo "ERROR: No .qcow2 found in $OUT_DIR" >&2
    exit 1
fi
BASE="${QCOW2%.qcow2}"
NAME="$(basename "$BASE")"
DISPLAY_NAME="Tizen64-${TRACK}"
[ "$TRACK" = "rolling" ] && FIRMWARE="efi" || FIRMWARE="bios"

export_vmware() {
    local vmdk="${BASE}.vmdk"
    local vmx="${BASE}.vmx"
    echo "=== Exporting VMware image: $(basename "$vmdk") + $(basename "$vmx") ==="
    qemu-img convert -f qcow2 -O vmdk -o subformat=streamOptimized "$QCOW2" "$vmdk"
    cat > "$vmx" <<VMX
.encoding = "UTF-8"
config.version = "8"
virtualHW.version = "21"
displayName = "${DISPLAY_NAME}"
guestOS = "other6xlinux-64"
firmware = "${FIRMWARE}"
memsize = "4096"
numvcpus = "4"
cpuid.coresPerSocket = "4"
vcpu.hotadd = "TRUE"
mem.hotadd = "TRUE"

# Modern PVSCSI storage (no floppy, no legacy IDE)
scsi0.present = "TRUE"
scsi0.virtualDev = "pvscsi"
scsi0:0.present = "TRUE"
scsi0:0.fileName = "$(basename "$vmdk")"
scsi0:0.deviceType = "disk"

# Explicitly disable floppy
floppy0.present = "FALSE"

# Modern vmxnet3 networking
ethernet0.present = "TRUE"
ethernet0.virtualDev = "vmxnet3"
ethernet0.connectionType = "nat"
ethernet0.addressType = "generated"

# USB xHCI + HDAudio + SVGA
usb_xhci.present = "TRUE"
sound.present = "TRUE"
sound.virtualDev = "hdaudio"
sound.autodetect = "TRUE"
svga.present = "TRUE"
svga.graphicsMemoryKB = "262144"

# Serial console (COM1)
serial0.present = "TRUE"
serial0.fileType = "thinprint"

# Clean power/time defaults
powerType.powerOff = "soft"
powerType.powerOn = "soft"
powerType.suspend = "soft"
powerType.reset = "soft"
VMX
    ls -lh "$vmdk" "$vmx"
}

export_vbox() {
    local vdi="${BASE}.vdi"
    local helper="${OUT_DIR}/create-${TRACK}-vbox.sh"
    echo "=== Exporting VirtualBox image: $(basename "$vdi") + $(basename "$helper") ==="
    qemu-img convert -f qcow2 -O vdi "$QCOW2" "$vdi"
    cat > "$helper" <<VBOX
#!/bin/bash
# Register and configure a modern VirtualBox VM for ${DISPLAY_NAME} (no floppy).
set -euo pipefail
VM_NAME="\${1:-${DISPLAY_NAME}}"
VDI_PATH="\$(cd "\$(dirname "\${BASH_SOURCE[0]}")" && pwd)/$(basename "$vdi")"

VBoxManage createvm --name "\$VM_NAME" --ostype "Linux_64" --register
VBoxManage modifyvm "\$VM_NAME" \
    --memory 4096 \
    --cpus 4 \
    --chipset ich9 \
    --firmware ${FIRMWARE} \
    --graphicscontroller vmsvga \
    --vram 128 \
    --nic1 nat \
    --nictype1 virtio \
    --audio-driver default \
    --audio-controller hda \
    --usb-xhci on \
    --boot1 disk --boot2 none --boot3 none --boot4 none \
    --uart1 0x3F8 4 --uartmode1 disconnected

VBoxManage storagectl "\$VM_NAME" --name "SATA" --add sata --controller IntelAhci --portcount 1 --bootable on
VBoxManage storageattach "\$VM_NAME" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "\$VDI_PATH"
echo "Created VirtualBox VM '\$VM_NAME'. Start with: VBoxManage startvm '\$VM_NAME'"
VBOX
    chmod 0755 "$helper"
    ls -lh "$vdi" "$helper"
}

case "$FORMAT" in
    vmware) export_vmware ;;
    vbox)   export_vbox ;;
    all)    export_vmware; export_vbox ;;
    *)
        echo "Usage: $0 [rolling|m10] [vmware|vbox|all]" >&2
        exit 1
        ;;
esac
echo "=== Export complete for $NAME ($FORMAT) ==="
