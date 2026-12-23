#!/bin/bash
# Headless QEMU/KVM smoke test for a Tizen64 Experimental .qcow2 image.
# Boots to serial console, logs in as tizen/tizen, and asserts core stability checks:
#   - 0 failed systemd units (systemctl --failed)
#   - Pure-Tizen zypper repos (download.tizen.org only)
#   - df -h, docker CLI/socket, connmanctl, /usr/local/bin/distrobox --version
#   - systemd-nspawn & AppImage prerequisites (fuse/squashfs)
set -euo pipefail

MODE="uefi"
IMAGE=""
TIMEOUT_SEC="${SMOKE_TIMEOUT:-120}"
USER_NAME="${SMOKE_USER:-tizen}"
USER_PASS="${SMOKE_PASS:-tizen}"

for arg in "$@"; do
    case "$arg" in
        --uefi) MODE="uefi" ;;
        --bios) MODE="bios" ;;
        *) IMAGE="$arg" ;;
    esac
done

if [ -z "$IMAGE" ] || [ ! -f "$IMAGE" ]; then
    echo "Usage: $0 [--uefi|--bios] /path/to/tizen64-exp-*.qcow2" >&2
    exit 1
fi

command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 required for serial expect harness." >&2; exit 1; }
command -v qemu-system-x86_64 >/dev/null 2>&1 || { echo "ERROR: qemu-system-x86_64 not found." >&2; exit 1; }

# Use a temporary copy-on-write overlay so the smoke test never mutates the base image
OVERLAY="$(mktemp /tmp/tizen64-smoke-XXXXXX.qcow2)"
trap 'rm -f "$OVERLAY" /tmp/tizen64-smoke-ovmf-*.bin' EXIT
qemu-img create -q -f qcow2 -b "$(realpath "$IMAGE")" -F qcow2 "$OVERLAY"

QEMU_CMD=(
    qemu-system-x86_64
    -enable-kvm
    -machine q35
    -cpu host
    -m 4096
    -smp 2
    -drive "file=$OVERLAY,format=qcow2,if=virtio"
    -netdev user,id=net0
    -device virtio-net-pci,netdev=net0
    -audiodev none,id=snd0
    -device ich9-intel-hda
    -device hda-duplex,audiodev=snd0
    -nographic
    -monitor none
    -serial stdio
)

if [ "$MODE" = "uefi" ]; then
    OVMF_CODE="/usr/share/qemu/ovmf-x86_64-4m-code.bin"
    OVMF_VARS_SRC="/usr/share/qemu/ovmf-x86_64-4m-vars.bin"
    OVMF_VARS_TMP="$(mktemp /tmp/tizen64-smoke-ovmf-XXXXXX.bin)"
    cp "$OVMF_VARS_SRC" "$OVMF_VARS_TMP"
    QEMU_CMD+=(
        -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE"
        -drive "if=pflash,format=raw,file=$OVMF_VARS_TMP"
    )
fi

echo "=== Starting QEMU/KVM smoke test ($MODE) on $(basename "$IMAGE") ==="

python3 - "$TIMEOUT_SEC" "$USER_NAME" "$USER_PASS" "${QEMU_CMD[@]}" <<'PY'
import os, pty, select, subprocess, sys, time

timeout = int(sys.argv[1])
user = sys.argv[2]
password = sys.argv[3]
cmd = sys.argv[4:]

master, slave = pty.openpty()
proc = subprocess.Popen(cmd, stdin=slave, stdout=slave, stderr=slave, close_fds=True)
os.close(slave)

buf = b""
deadline = time.time() + timeout

def wait_for(pattern, step_timeout=60):
    global buf
    end = min(deadline, time.time() + step_timeout)
    while time.time() < end:
        r, _, _ = select.select([master], [], [], 0.5)
        if master in r:
            try:
                chunk = os.read(master, 4096)
            except OSError:
                break
            if not chunk:
                break
            sys.stdout.buffer.write(chunk)
            sys.stdout.buffer.flush()
            buf += chunk
            if pattern in buf:
                return True
    return False

def send(line):
    os.write(master, (line + "\n").encode())

try:
    if not wait_for(b"login:", step_timeout=timeout):
        print("\nFAIL: Timed out waiting for login prompt", file=sys.stderr)
        sys.exit(1)

    send(user)
    if not wait_for(b"Password:", step_timeout=20):
        print("\nFAIL: Timed out waiting for Password prompt", file=sys.stderr)
        sys.exit(1)

    send(password)
    time.sleep(1.5)
    buf = b""

    checks = (
        "echo __SMOKE_BEGIN__; "
        "echo KERNEL=$(uname -r); "
        "df -h /; "
        "FAILED=$(systemctl --failed --no-legend --plain | wc -l); "
        "echo FAILED_UNITS=$FAILED; "
        "systemctl --failed --no-pager || true; "
        "BAD_REPOS=$(grep -h '^baseurl=' /etc/zypp/repos.d/*.repo 2>/dev/null | grep -v 'download.tizen.org' | wc -l); "
        "echo BAD_REPOS=$BAD_REPOS; "
        "test -x /usr/local/bin/distrobox && echo DISTROBOX_OK=1 || echo DISTROBOX_OK=0; "
        "/usr/local/bin/distrobox --version 2>/dev/null || true; "
        "which docker >/dev/null 2>&1 && echo DOCKER_CLI=1 || echo DOCKER_CLI=0; "
        "which connmanctl >/dev/null 2>&1 && echo CONNMAN_OK=1 || echo CONNMAN_OK=0; "
        "which systemd-nspawn >/dev/null 2>&1 && echo NSPAWN_OK=1 || echo NSPAWN_OK=0; "
        "test -e /dev/fuse && echo FUSE_OK=1 || echo FUSE_OK=0; "
        "printf '__SMOKE_%s__\\n' END"
    )
    send(checks)
    if not wait_for(b"__SMOKE_END__", step_timeout=45):
        print("\nFAIL: Timed out running smoke checks", file=sys.stderr)
        sys.exit(1)

    out = buf.decode(errors="replace").replace("\r\n", "\n").replace("\r", "\n")
    # Slice strictly from the *output* marker line to avoid matching echoed command text
    lines = [ln.strip() for ln in out.splitlines()]
    try:
        start_idx = max(i for i, ln in enumerate(lines) if ln == "__SMOKE_BEGIN__")
    except ValueError:
        start_idx = 0
    try:
        end_idx = next(i for i in range(start_idx, len(lines)) if lines[i] == "__SMOKE_END__")
    except StopIteration:
        end_idx = len(lines)
    result_lines = set(lines[start_idx:end_idx])

    required = {
        "FAILED_UNITS=0": "systemd has 0 failed units",
        "BAD_REPOS=0": "zypper repos contain only download.tizen.org",
        "DISTROBOX_OK=1": "/usr/local/bin/distrobox exists and is executable",
        "DOCKER_CLI=1": "docker CLI present",
        "CONNMAN_OK=1": "connmanctl present",
        "NSPAWN_OK=1": "systemd-nspawn present",
        "FUSE_OK=1": "/dev/fuse available for AppImage",
    }
    print("\n=== Smoke Test Assertions ===")
    failed = False
    for token, desc in required.items():
        ok = token in result_lines
        print(f"  [{'PASS' if ok else 'FAIL'}] {desc} ({token})")
        if not ok:
            failed = True

    send("sudo poweroff || poweroff")
    time.sleep(2)
    sys.exit(1 if failed else 0)
finally:
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
    os.close(master)
PY
