#!/bin/bash
# Build the OCI-agnostic Tizen64 Experimental builder container (Podman or Docker)
# using registry.opensuse.org/opensuse/distrobox-packaging:latest.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="${TIZEN64_BUILDER_IMAGE:-tizen64-exp-builder:latest}"
BASE_IMAGE="${TIZEN64_BASE_IMAGE:-registry.opensuse.org/opensuse/distrobox-packaging:latest}"
TMP_CTR="tizen64-builder-init-$$"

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

echo "Building $IMAGE_NAME from $BASE_IMAGE with $ENGINE..."
"$ENGINE" pull "$BASE_IMAGE"
"$ENGINE" rm -f "$TMP_CTR" >/dev/null 2>&1 || true
"$ENGINE" run --name "$TMP_CTR" "$BASE_IMAGE" /bin/bash -euxo pipefail -c '
    zypper --non-interactive --gpg-auto-import-keys refresh
    zypper --non-interactive install --allow-downgrade --no-recommends \
      python3-kiwi \
      zypper \
      rpm \
      parted \
      gptfdisk \
      dosfstools \
      e2fsprogs \
      btrfsprogs \
      squashfs \
      xorriso \
      mtools \
      qemu-tools \
      grub2-x86_64-efi \
      grub2-i386-pc \
      kpartx \
      util-linux \
      tar \
      gzip \
      xz \
      zstd \
      curl \
      ca-certificates \
      findutils \
      which \
      rsync \
      cpio \
      bc \
      binutils \
      createrepo_c \
      device-mapper \
      e2fsprogs-devel
    zypper clean --all
'
"$ENGINE" commit \
    --change 'WORKDIR /workspace' \
    --change 'CMD ["/bin/bash"]' \
    "$TMP_CTR" "$IMAGE_NAME"
"$ENGINE" rm -f "$TMP_CTR" >/dev/null 2>&1 || true
echo "Done: $IMAGE_NAME"
