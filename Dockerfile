# Tizen64 Experimental — OCI-Agnostic Builder Container (Podman / Docker)
# NOTE: Builder host tools live in this container (openSUSE Tumbleweed).
#       The TARGET rootfs built by KIWI / mic pulls 100% from download.tizen.org ONLY.
FROM registry.opensuse.org/opensuse/tumbleweed:latest

RUN zypper --non-interactive refresh && \
    zypper --non-interactive install --no-recommends \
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
      e2fsprogs-devel \
    && zypper clean --all

WORKDIR /workspace
CMD ["/bin/bash"]
