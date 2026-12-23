#!/bin/bash
# Finalize a pure-Tizen KIWI .raw image for QEMU/KVM only:
#   - m10:     Legacy BIOS GRUB2 (i386-pc -> p1 bios_grub)
#   - rolling: Hybrid GRUB2 (BIOS i386-pc + UEFI x86_64-efi -> /EFI/BOOT/BOOTX64.EFI)
# Runs a SMACK mount/unit hygiene scan, then converts .raw -> .qcow2.
set -euo pipefail

TRACK="${1:-m10}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="${TIZEN64_BUILDER_IMAGE:-tizen64-exp-builder:latest}"
OUT_DIR="$ROOT_DIR/out/$TRACK"

RAW_FILE="$(find "$OUT_DIR" -maxdepth 1 -name '*.raw' | head -n1 || true)"
if [ -z "$RAW_FILE" ]; then
    echo "ERROR: No .raw image found in $OUT_DIR" >&2
    exit 1
fi
RAW_BASE="$(basename "$RAW_FILE")"
CONTAINER_RAW="/workspace/out/$TRACK/$RAW_BASE"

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

echo "=== Finalizing QEMU/KVM image ($TRACK) on $RAW_BASE ($ENGINE) ==="
"$ENGINE" run -i --rm --privileged \
    -v /dev:/dev \
    -v "$ROOT_DIR:/workspace:z" \
    "$IMAGE_NAME" \
    bash -s "$CONTAINER_RAW" "$TRACK" "$(id -u)" "$(id -g)" <<'EOF'
set -euo pipefail
RAW="$1"
TRACK="$2"
HOST_UID="$3"
HOST_GID="$4"
MNT="/mnt/tizen64"
mkdir -p "$MNT"

LOOP="$(losetup -fP --show "$RAW")"
cleanup() {
    umount "$MNT/boot/efi" 2>/dev/null || true
    umount "$MNT" 2>/dev/null || true
    losetup -d "$LOOP" 2>/dev/null || true
}
trap cleanup EXIT

echo "Attached $RAW -> $LOOP"
P_EFI="${LOOP}p2"
P_SWAP="${LOOP}p3"
P_ROOT="${LOOP}p4"

# Ensure partition device nodes exist (wait briefly for udev/kernel partition scan)
partprobe "$LOOP" 2>/dev/null || true
for p in "$P_EFI" "$P_SWAP" "$P_ROOT"; do
    for _ in $(seq 1 20); do
        [ -b "$p" ] && break
        sleep 0.25
    done
    if [ ! -b "$p" ]; then
        echo "ERROR: Missing partition device $p" >&2
        exit 1
    fi
done

mount "$P_ROOT" "$MNT"
mkdir -p "$MNT/boot/efi"
mount "$P_EFI" "$MNT/boot/efi"

ROOT_UUID="$(blkid -s UUID -o value "$P_ROOT")"
EFI_UUID="$(blkid -s UUID -o value "$P_EFI")"
SWAP_UUID="$(blkid -s UUID -o value "$P_SWAP")"
echo "UUIDs: root=$ROOT_UUID efi=$EFI_UUID swap=$SWAP_UUID"

# Find kernel & optional initrd
KERNEL="$(ls -1 "$MNT/boot"/bzImage* "$MNT/boot"/vmlinuz* 2>/dev/null | head -n1 || true)"
INITRD="$(ls -1 "$MNT/boot"/initramfs* "$MNT/boot"/initrd* 2>/dev/null | grep -v '/initrd$' | head -n1 || true)"
if [ -z "$KERNEL" ]; then
    echo "ERROR: No kernel image found in $MNT/boot/" >&2
    exit 1
fi
KERNEL_REL="/boot/$(basename "$KERNEL")"
INITRD_LINE=""
if [ -n "$INITRD" ] && [ "$(stat -c%s "$INITRD")" -gt 1024 ]; then
    INITRD_LINE="    initrd /boot/$(basename "$INITRD")"
fi
echo "Kernel: $KERNEL_REL"
[ -n "$INITRD_LINE" ] && echo "Initrd: $INITRD_LINE" || echo "Initrd: (none/stub - booting direct)"

# Ensure /etc/mtab symlink & API filesystem wrapper for Tizen emulator initrd
ln -sf /proc/self/mounts "$MNT/etc/mtab"
cat > "$MNT/sbin/tizen64-init" <<'INITSH'
#!/bin/sh
[ -e /proc/self/mounts ] || mount -t proc proc /proc
[ -d /sys/kernel ] || mount -t sysfs sysfs /sys
[ -e /dev/null ] || mount -t devtmpfs devtmpfs /dev
mount -t tmpfs -o mode=755,nosuid,nodev tmpfs /run 2>/dev/null || true
mount -t tmpfs -o mode=755,nosuid,nodev,noexec tmpfs /sys/fs/cgroup 2>/dev/null || true
mkdir -p /sys/fs/cgroup/systemd
mount -t cgroup -o none,name=systemd cgroup /sys/fs/cgroup/systemd 2>/dev/null || true
exec /lib/systemd/systemd "$@"
INITSH
chmod 0755 "$MNT/sbin/tizen64-init"

# Apply shared Tizen GNU/Linux compatibility overlay (shared by KIWI and future MIC builds)
OVERLAY_DIR="/workspace/overlay/tizen-gnu-linux"
if [ -d "$OVERLAY_DIR" ]; then
    echo "--- Applying shared overlay: $OVERLAY_DIR ---"
    # Tizen symlinks /etc/docker -> /opt/etc/docker; ensure target exists so files follow it
    if [ -L "$MNT/etc/docker" ]; then
        DOCKER_LINK_TARGET="$(readlink "$MNT/etc/docker")"
        case "$DOCKER_LINK_TARGET" in
            /*) mkdir -p "$MNT$DOCKER_LINK_TARGET" ;;
            *)  mkdir -p "$MNT/etc/$DOCKER_LINK_TARGET" ;;
        esac
    fi
    # Replace symlinked /etc/resolv.conf with a static file for QEMU/SLIRP
    rm -f "$MNT/etc/resolv.conf"
    # Copy file-by-file with root:root ownership (handles Tizen's /etc/docker -> /opt/etc/docker symlink)
    (cd "$OVERLAY_DIR" && find . -type f | sort) | while IFS= read -r rel; do
        rel="${rel#./}"
        dest="$MNT/$rel"
        case "$rel" in
            etc/docker/*)
                if [ -L "$MNT/etc/docker" ]; then
                    target="$(readlink "$MNT/etc/docker")"
                    sub="${rel#etc/docker/}"
                    case "$target" in
                        /*) dest="$MNT$target/$sub" ;;
                        *)  dest="$MNT/etc/$target/$sub" ;;
                    esac
                fi
                ;;
        esac
        mkdir -p "$(dirname "$dest")"
        mode="0644"
        case "$rel" in
            usr/local/bin/*) mode="0755" ;;
            etc/sudoers.d/*) mode="0440" ;;
        esac
        install -o 0 -g 0 -m "$mode" "$OVERLAY_DIR/$rel" "$dest"
    done
    # Ensure /etc/ssh and /etc/ssh/sshd_config.d are root:root owned
    chown 0:0 "$MNT/etc/ssh" "$MNT/etc/ssh/sshd_config.d" 2>/dev/null || true
else
    echo "ERROR: Missing shared overlay directory: $OVERLAY_DIR" >&2
    exit 1
fi

# Default timezone -> UTC
if [ -f "$MNT/usr/share/zoneinfo/UTC" ]; then
    ln -sf /usr/share/zoneinfo/UTC "$MNT/etc/localtime"
fi

# Ensure sshd applies warning banner & local QEMU defaults (works on both OpenSSH 7.7p1 M10 and 10.6p2 Rolling)
if [ -f "$MNT/etc/ssh/sshd_config" ]; then
    if ! grep -qE '^# Tizen64 Experimental SSH defaults' "$MNT/etc/ssh/sshd_config"; then
        cat >> "$MNT/etc/ssh/sshd_config" <<'SSHDCFG'

# Tizen64 Experimental SSH defaults (fallback for OpenSSH < 8.2 without Include)
PermitRootLogin yes
PasswordAuthentication yes
Banner /etc/issue.net
PrintMotd yes
SSHDCFG
    fi
fi

# Add GNU/Linux aliases for Tizen's docker-engine.{service,socket}
if [ -f "$MNT/usr/lib/systemd/system/docker-engine.service" ]; then
    ln -sf /usr/lib/systemd/system/docker-engine.service "$MNT/etc/systemd/system/docker.service"
fi
if [ -f "$MNT/usr/lib/systemd/system/docker-engine.socket" ]; then
    ln -sf /usr/lib/systemd/system/docker-engine.socket "$MNT/etc/systemd/system/docker.socket"
fi

# Enable local console login on tty1 (so QEMU GTK window & bare-metal monitors show login:)
mkdir -p "$MNT/etc/systemd/system/getty.target.wants"
if [ -f "$MNT/usr/lib/systemd/system/getty@.service" ]; then
    ln -sf /usr/lib/systemd/system/getty@.service "$MNT/etc/systemd/system/getty.target.wants/getty@tty1.service"
fi

# Tizen GNU/Linux compat: allow non-root users to run connmanctl & talk to net.connman over D-Bus
# (connmand is also 0500 network_fw:network_fw, which fails with 203/EXEC under User=root)
for bin in /usr/bin/connmanctl /usr/bin/connmand; do
    if [ -f "$MNT$bin" ]; then
        chmod 0755 "$MNT$bin"
    fi
done
mkdir -p "$MNT/run/connman"

# Allow tizen user to read systemd journal logs cleanly
chroot "$MNT" /bin/sh -c 'getent group systemd-journal >/dev/null 2>&1 && usermod -aG systemd-journal tizen || true' 2>/dev/null || true

# Mask SMACK-only / appliance-only units that always fail when SMACK is disabled on PC/QEMU
for unit in \
    security-manager-rules-loader.service \
    hal-backend-service.service \
    hal-backend-service.socket \
    hal-compatibility-checker.service \
    buxton2.service \
    buxton2.socket \
    dlog_logger.service; do
    if [ -f "$MNT/usr/lib/systemd/system/$unit" ]; then
        ln -sf /dev/null "$MNT/etc/systemd/system/$unit"
    fi
done

# Populate 100% pure-Tizen zypper repos in /etc/zypp/repos.d/
mkdir -p "$MNT/etc/zypp/repos.d"
if [ "$TRACK" = "m10" ]; then
    cat > "$MNT/etc/zypp/repos.d/tizen-10-base.repo" <<'REPO'
[tizen-10-base]
name=Tizen 10.0 Milestone - Base
enabled=1
autorefresh=1
baseurl=https://download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/Tizen-10.0-Base/latest/repos/standard/packages/
type=rpm-md
priority=10
gpgcheck=0
REPO
    cat > "$MNT/etc/zypp/repos.d/tizen-10-unified.repo" <<'REPO'
[tizen-10-unified]
name=Tizen 10.0 Milestone - Unified
enabled=1
autorefresh=1
baseurl=https://download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/Tizen-10.0-Unified/latest/repos/standard/packages/
type=rpm-md
priority=20
gpgcheck=0
REPO
else
    cat > "$MNT/etc/zypp/repos.d/tizen-rolling-base.repo" <<'REPO'
[tizen-rolling-base]
name=Tizen Rolling Snapshot - Base
enabled=1
autorefresh=1
baseurl=https://download.tizen.org/snapshots/TIZEN/Tizen/Tizen-Base/latest/repos/standard/packages/
type=rpm-md
priority=10
gpgcheck=0
REPO
    cat > "$MNT/etc/zypp/repos.d/tizen-rolling-unified.repo" <<'REPO'
[tizen-rolling-unified]
name=Tizen Rolling Snapshot - Unified
enabled=1
autorefresh=1
baseurl=https://download.tizen.org/snapshots/TIZEN/Tizen/Tizen-Unified/latest/repos/standard/packages/
type=rpm-md
priority=20
gpgcheck=0
REPO
fi

# Ensure /etc/fstab uses exact UUIDs
cat > "$MNT/etc/fstab" <<FSTAB
UUID=$ROOT_UUID  /          ext4  defaults,noatime  0 1
UUID=$EFI_UUID   /boot/efi  vfat  umask=0077        0 2
UUID=$SWAP_UUID  none       swap  sw                0 0
FSTAB

# Write grub.cfg (both default SMACK-disabled & optional SMACK-enforcing toggle)
mkdir -p "$MNT/boot/grub2" "$MNT/boot/grub" "$MNT/boot/efi/EFI/BOOT"
GRUB_CFG="$(cat <<CFG
set timeout=5
set default=0
serial --unit=0 --speed=115200
terminal_input console serial
terminal_output console serial

menuentry "Tizen64 Experimental ($TRACK) — SMACK Disabled (Default)" {
    search --no-floppy --fs-uuid --set=root $ROOT_UUID
    linux $KERNEL_REL root=UUID=$ROOT_UUID rw init=/sbin/tizen64-init systemd.unified_cgroup_hierarchy=0 console=tty0 console=ttyS0,115200n8 security=none smack=0 ibt=off audit=0
$INITRD_LINE
}

menuentry "Tizen64 Experimental ($TRACK) — SMACK Enabled (Testing)" {
    search --no-floppy --fs-uuid --set=root $ROOT_UUID
    linux $KERNEL_REL root=UUID=$ROOT_UUID rw init=/sbin/tizen64-init systemd.unified_cgroup_hierarchy=0 console=tty0 console=ttyS0,115200n8 security=smack ibt=off audit=0
$INITRD_LINE
}
CFG
)"
echo "$GRUB_CFG" > "$MNT/boot/grub2/grub.cfg"
echo "$GRUB_CFG" > "$MNT/boot/grub/grub.cfg"
echo "$GRUB_CFG" > "$MNT/boot/efi/EFI/BOOT/grub.cfg"

# Scan mounted rootfs for SMACK mount options / unit assumptions that fail with SMACK disabled
echo "--- Scanning rootfs for SMACK assumptions (units, fstab, scripts) ---"
SMACK_HITS="$(grep -rnE 'smackfsroot|smackfsdef|smackfsfloor|smackfshat|smackfsaccess|security\.SMACK64' \
    "$MNT/usr/lib/systemd/system" "$MNT/etc/systemd/system" "$MNT/etc/fstab" 2>/dev/null | head -n 40 || true)"
if [ -n "$SMACK_HITS" ]; then
    echo "WARNING: Found SMACK references in systemd units/fstab:"
    echo "$SMACK_HITS"
else
    echo "OK: No unmitigated SMACK mount/xattr references found in systemd units or fstab."
fi

# Install GRUB2 from builder container host (m10 = Legacy BIOS only; rolling = BIOS + UEFI)
echo "--- Installing legacy BIOS GRUB2 (i386-pc -> p1 bios_grub) ---"
grub2-install --target=i386-pc \
    --boot-directory="$MNT/boot" \
    --directory=/usr/share/grub2/i386-pc \
    --recheck --force "$LOOP"

if [ "$TRACK" != "m10" ]; then
    echo "--- Installing UEFI GRUB2 (x86_64-efi -> /EFI/BOOT/BOOTX64.EFI) ---"
    grub2-install --target=x86_64-efi \
        --efi-directory="$MNT/boot/efi" \
        --boot-directory="$MNT/boot" \
        --directory=/usr/share/grub2/x86_64-efi \
        --removable --no-nvram "$LOOP"
else
    echo "--- Skipping UEFI GRUB2 on m10 (Legacy BIOS only per locked plan) ---"
fi

sync
echo "=== GRUB2 installation complete! ==="
cleanup
trap - EXIT

QCOW2="${RAW%.raw}.qcow2"
echo "=== Converting $(basename "$RAW") -> $(basename "$QCOW2") ==="
rm -f "$QCOW2"
qemu-img convert -f raw -O qcow2 "$RAW" "$QCOW2"
chown "$HOST_UID:$HOST_GID" "$QCOW2" 2>/dev/null || true
chmod 0644 "$QCOW2" 2>/dev/null || true
EOF

QCOW2="${RAW_FILE%.raw}.qcow2"
ls -lh "$QCOW2"
echo "=== DONE! ==="
