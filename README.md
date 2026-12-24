# Tizen64 — Tizen GNU/Linux (Experimental `x86_64`)

> **Disclaimer:** Tizen64 is an **unofficial, independent personal project**. It is **not** affiliated with, sponsored by, endorsed by, or connected to **Samsung Electronics** or the **Linux Foundation**. "Tizen" is a trademark of the Linux Foundation.

**Tizen64** is a FOSS-focused, mutable, **CLI-first (no GUI)** `x86_64` GNU/Linux-style distribution built from official **Tizen** repositories (`download.tizen.org`) plus Tizen64's own neutral Phase 2 RPMs — **zero third-party distro RPM repos mixed in**.

Instead of keeping Tizen locked down for TVs, watches, or appliances, Tizen64 gives you a writable rootfs, a custom **SMACK-free `6.18.67-tizen64` LTS kernel**, monolithic upstream **`linux-firmware` (`20261124`)**, `systemd`, `ssh` + `sudo`, modern networking (**NetworkManager** + **ModemManager**), **Flatpak**, **Docker** + **Distrobox**, and ready-to-boot images for **QEMU/KVM**, **VMware**, **VirtualBox**, and **bare-metal Live ISO** testing.

---

## Highlights

- **Custom Kernel (`kernel-tizen64 6.18.67-tizen64` + `headers`)** — Replaces `emulator-kernel` on **both** Rolling and M10. Built with a Fedora-aligned `x86_64` config fragment, **SMACK compiled out** (`# CONFIG_SECURITY_SMACK is not set`), single clean GRUB2 boot entry, container/overlay2/eBPF/EFI/NVMe/Wi-Fi/GPU drivers, and **VMware + VirtualBox guest drivers** (no floppy).
- **Monolithic `linux-firmware` (`20261124`)** — Older Ubuntu LTS-style single `noarch` RPM bundling all redistributable upstream firmware blobs.
- **Native `tizen-gnu-linux-compat` RPM** — Replaces manual overlay copying with a proper RPM owning `systemd` drop-ins, `docker-engine` defaults (`overlay2`, log rotation, `live-restore`), `zypper dup` blocker, SSH/login banners, vendored `distrobox 1.8.2.5`, and `tizen64-box`.
- **Full Gap-Closure RPM Stack** (built per-track via local `createrepo_c` `rpm-md` repo, stripped from final image):
  - **Editors & CLI:** `nano`, `micro`, `htop`, `fastfetch`, `git`, `wget`, `tmux`, `screen`, `tree`, `pciutils`, `gptfdisk`, `ncdu`, `traceroute`
  - **Storage & Boot:** `xfsprogs`, `snapper`, `btrfs-progs`, `grub2` (`i386-pc` + `x86_64-efi`), `dracut`
  - **Networking & WWAN:** `NetworkManager` (`nmcli`/`nmtui`), `ModemManager`, `libndp`, `jansson`, `libmbim`, `libqmi`
  - **Sandboxed Apps:** `flatpak 1.16.0`, `appstream`, `ostree`, `xdg-dbus-proxy` (+ upstream `bubblewrap`, `fuse`, `squashfs`)
  - **VM Guest Agents:** `qemu-guest-agent`, `open-vm-tools` (+ optional `open-vm-tools-desktop` subpackage for future Wayland builds), `virtualbox-guest-additions`
- **Multi-Target Boot & Exports:**
  - **QEMU/KVM** (`.qcow2.zst` — UEFI primary on Rolling, Legacy BIOS on M10)
  - **VMware** (streamOptimized `.vmdk.zst` + HW v21 PVSCSI/`vmxnet3` `.vmx`, no floppy)
  - **VirtualBox** (`.vdi.zst` + modern ICH9/SATA/VMSVGA/virtio-net `VBoxManage` helper, no floppy)
  - **Bare-Metal Live ISO** (hybrid BIOS+UEFI `zstd` SquashFS live test image, no installer)

---

## Tracks

| Track | Role | Base Repos | Kernel | Audio | Primary Boot |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Rolling** (`tizen64-rolling-YYYYMMDD`) | Primary dev track | `snapshots/TIZEN/Tizen/` (`Base` + `Unified`) | `6.18.67-tizen64` (+ `headers`) | `pipewire` | Hybrid BIOS+UEFI GRUB2 |
| **M10** (`tizen64-m10-v0.x`) | Legacy-stable fallback | `releases/milestone/TIZEN/Tizen-10.0/` | `6.18.67-tizen64` (+ `headers`) | `pulseaudio` | Legacy BIOS GRUB2 |

---

## Important Warnings

### Default Credentials (Local Bring-Up Only)
- User: **`tizen`** / password **`tizen`** (`sudo` enabled)
- Root: **`root`** / password **`tizen`**

`sshd` stays enabled for local VM bring-up and displays a login warning banner. **Change both passwords with `passwd` before exposing any VM or machine to a network.**

### Don't Run `zypper dup`
On Tizen repos, `zypper dup` / `dist-upgrade` can falsely reinstall identical packages. `/usr/local/bin/zypper` blocks it and reminds you to use **`zypper up`** (or replace the image with a newer pinned snapshot).

### Upstream Repo Signing (`gpgcheck=0`)
Official `download.tizen.org` `repodata/` directories do not ship `repomd.xml.asc` or `repomd.xml.key`. Tizen64 uses HTTPS + pinned `repomd.xml` SHA-256 checksums verified by [scripts/verify-repos.sh](scripts/verify-repos.sh) against [sources.lock](sources.lock).

---

## Quick Start (Build Locally)

Requirements: Linux with **Docker or Podman**, **QEMU/KVM**, and **`qemu-img`**.

```bash
# 1. Verify pinned Tizen repo checksums
./scripts/verify-repos.sh all

# 2. Build OCI containers (KIWI NG + dedicated rpmbuild)
./scripts/build-container.sh
./scripts/build-rpms.sh container

# 3. Build common & per-track RPMs, then index local rpm-md repo
./scripts/build-rpms.sh --track common common
./scripts/build-rpms.sh --track rolling cli
./scripts/build-rpms.sh --track rolling wave2b
./scripts/build-rpms.sh --track rolling flatpak-stack
./scripts/build-rpms.sh --track rolling vm-agents
./scripts/build-local-repo.sh rolling

# 4. Build, finalize, and export VM images
./scripts/build-kiwi.sh rolling
./scripts/build-kiwi.sh create-rolling
./scripts/finalize-hybrid-image.sh rolling
./scripts/export-vm-images.sh rolling all   # VMware .vmdk/.vmx + VirtualBox .vdi

# 5. Optional: build bare-metal hybrid Live ISO (no installer)
./scripts/build-live-iso.sh rolling

# 6. Boot or smoke-test in QEMU/KVM
./scripts/smoke-test-qemu.sh --uefi out/rolling/tizen64-exp-rolling.x86_64-10.0.0.qcow2
./scripts/run-qemu.sh --uefi out/rolling/tizen64-exp-rolling.x86_64-10.0.0.qcow2
```

For **M10**, replace `rolling` with `m10` and `--uefi` with `--bios`.

---

## Container Bridge (`tizen64-box` & Distrobox)

```bash
tizen64-box debian     # Debian stable
tizen64-box alpine     # Alpine latest
tizen64-box arch       # Arch Linux
tizen64-box ubuntu     # Ubuntu LTS
tizen64-box list       # list existing boxes
```

Runs via `distrobox` on pre-tuned `docker-engine` (`overlay2`, log rotation, `live-restore`). **Flatpak** (`flatpak 1.16.0`) and `systemd-nspawn` are also included.

---

## GitHub Actions Workflows

| Workflow | Purpose |
| :--- | :--- |
| [.github/workflows/release-qcow2.yml](.github/workflows/release-qcow2.yml) | Unified RPM + VM pipeline: caches common & per-track RPMs, indexes `tizen64-local`, builds/releases **QEMU/KVM** (`.qcow2.zst`), **VMware** (`.vmdk.zst`/`.vmx`), and **VirtualBox** (`.vdi.zst`/helper) for `rolling`, `m10`, or `both`. |
| [.github/workflows/release-live-iso.yml](.github/workflows/release-live-iso.yml) | Builds a bare-metal hybrid BIOS+UEFI **Live ISO** (SquashFS, no installer) for testing on real `x86_64` hardware. |
| [.github/workflows/build-rpms.yml](.github/workflows/build-rpms.yml) | Standalone RPM builder for debugging individual Phase 2 packages (`compat`, `nano`, `linux-firmware`, `kernel`, `all`). |

---

## Repository Layout

```text
.
├── .github/workflows/          # Unified VM, Live ISO, and standalone RPM workflows
├── Dockerfile                  # Host OCI builder (openSUSE Tumbleweed + KIWI NG + xorriso + createrepo_c)
├── Dockerfile.rpmbuild         # Dedicated rpmbuild container for kernel, firmware & gap RPMs
├── sources.lock                # Pinned Tizen URLs + repomd.xml SHA-256 checksums
├── kiwi/{rolling,m10}/         # KIWI NG image definitions
├── kickstart/{rolling,m10}.ks  # Official MIC kickstart templates (parity target)
├── overlay/tizen-gnu-linux/    # Source tree packaged into tizen-gnu-linux-compat RPM
├── packaging/rpm/              # 33 Phase 2 / Wave 2B / Flatpak / VM agent RPM specs
├── scripts/                    # Builders, local repo indexer, VM exporter, Live ISO, QEMU smoke test
└── docs/                       # Implementation plan, gap status, package audit, exclusions
```

---

## Documentation

- [docs/implementation-plan.md](docs/implementation-plan.md) — Locked implementation plan & roadmap
- [docs/tizen10-gaps.md](docs/tizen10-gaps.md) — Gap audit & current resolution status
- [docs/tizen10-pkg-audit.md](docs/tizen10-pkg-audit.md) — Official Tizen package audit
- [docs/exclusions.md](docs/exclusions.md) — Excluded appliance/GUI/profile packages

---

## License

Build scripts, overlays, specs, and documentation are licensed under **`GPL-2.0-or-later`** — see [LICENSE](LICENSE). Vendored `distrobox` scripts remain under their upstream license (`GPL-3.0-only`). Built images include packages under their respective upstream open-source licenses.

**Topics / Tags:** `tizen` `tizen-gnu-linux` `tizen64` `linux-distribution` `x86-64` `qemu-kvm` `vmware` `virtualbox` `live-iso` `kiwi-ng` `rpmbuild` `custom-kernel` `linux-firmware` `flatpak` `networkmanager` `modemmanager` `docker` `distrobox` `cli` `foss`
