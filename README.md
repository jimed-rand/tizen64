# Tizen64

Tizen64 or Tizen GNU/Linux, the pure Tizen with the freedom!

> **Disclaimer:** Tizen64 is an unofficial personal project. It is not affiliated with, endorsed by, or connected to Samsung Electronics or the Linux Foundation. "Tizen" is a trademark of the Linux Foundation.

Tizen usually ships locked down for TVs, watches, phones, and appliances. Tizen64 takes official `x86_64` packages from `download.tizen.org`, adds our own neutral RPMs where Tizen leaves gaps, and turns it into a writable, CLI-first GNU/Linux system you can run in virtual machines (QEMU/KVM, VMware, VirtualBox, etc) or boot as a Live ISO on bare-metal hardware.

---

## Tracks

| Track | Base Repos | Kernel | Audio | Primary Boot |
| :--- | :--- | :--- | :--- | :--- |
| **Rolling** (`tizen64-rolling-YYYYMMDD`) | `snapshots/TIZEN/Tizen/` (`Base` + `Unified`) | `6.18.67-tizen64` (+ `headers`) | `pipewire` | Hybrid BIOS+UEFI GRUB2 |
| **M10** (`tizen64-m10-v0.x`) | `releases/milestone/TIZEN/Tizen-10.0/` | `6.18.67-tizen64` (+ `headers`) | `pulseaudio` | Legacy BIOS GRUB2 |

## What's Inside

- **Kernel & firmware:** custom `kernel-tizen64 6.18.67-tizen64` (+ `headers`) replacing `emulator-kernel` on both tracks, SMACK compiled out, VMware + VirtualBox guest drivers enabled (no floppy), and monolithic `linux-firmware 20261124`.
- **Compat RPM:** `tizen-gnu-linux-compat` replaces manual overlay copying and ships `systemd` drop-ins, `docker-engine` defaults, login/SSH warning banners, the `zypper dup` blocker, vendored `distrobox 1.8.2.5`, and `tizen64-box`.
- **Core system RPMs:** `systemd 262.2` (with bootstrap file lists for minimal builds), `rpm`, `libzypp`, and `zypper`.
- **CLI & storage RPMs:** `nano`, `micro`, `htop`, `fastfetch`, `git`, `wget`, `tmux`, `screen`, `tree`, `pciutils`, `gptfdisk`, `ncdu`, `traceroute`, `xfsprogs`, `snapper`, `grub2`, `dracut`.
- **Networking & apps:** `NetworkManager` (`nmcli`/`nmtui`), `ModemManager`, `libndp`, `jansson`, `libmbim`, `libqmi`, `flatpak 1.16.0`, `appstream`, `ostree`, `xdg-dbus-proxy`.
- **VM agents:** `qemu-guest-agent`, `open-vm-tools` (plus optional `open-vm-tools-desktop` subpackage for later Wayland builds), `virtualbox-guest-additions`.

All custom RPMs are indexed into a temporary local `rpm-md` repo (`createrepo_c`) during image assembly and stripped from `/etc/zypp/repos.d/` at finalize time.

---

## Warnings

- **Default login (local bring-up only):** `tizen` / `tizen` (`sudo`) and `root` / `tizen`. `sshd` is enabled by default with a warning banner. Change both passwords before exposing a VM or machine to a network.
- **Do not run `zypper dup`:** on Tizen repos it can falsely reinstall identical packages. `/usr/local/bin/zypper` blocks it; use `zypper up` or swap to a newer image instead.
- **Upstream signing (`gpgcheck=0`):** `download.tizen.org` ships no `repomd.xml.asc` or `repomd.xml.key`. Repo integrity uses HTTPS plus pinned SHA-256 checksums checked by [scripts/verify-repos.sh](scripts/verify-repos.sh) against [sources.lock](sources.lock).

---

## Build Locally

You need Linux with Docker or Podman, QEMU/KVM, and `qemu-img`.

Both the RPM builder and the KIWI image builder run on top of `registry.opensuse.org/opensuse/distrobox-packaging:latest` instead of custom Dockerfiles. RPM build dependencies are pulled straight from [installed-packages-table.txt](installed-packages-table.txt), and you can run `./scripts/audit-rpms.sh` before building to catch missing `BuildRequires` or spec syntax errors early.

```bash
./scripts/verify-repos.sh all
./scripts/audit-rpms.sh
./scripts/build-container.sh
./scripts/build-rpms.sh container

./scripts/build-rpms.sh --track common common
./scripts/build-rpms.sh --track rolling cli
./scripts/build-rpms.sh --track rolling wave2b
./scripts/build-rpms.sh --track rolling flatpak-stack
./scripts/build-rpms.sh --track rolling vm-agents
./scripts/build-local-repo.sh rolling

./scripts/build-kiwi.sh rolling
./scripts/build-kiwi.sh create-rolling
./scripts/finalize-hybrid-image.sh rolling
./scripts/export-vm-images.sh rolling all   # VMware .vmdk/.vmx + VirtualBox .vdi
./scripts/build-live-iso.sh rolling        # Optional bare-metal Live ISO (no installer)

./scripts/smoke-test-qemu.sh --uefi out/rolling/tizen64-exp-rolling.x86_64-10.0.0.qcow2
./scripts/run-qemu.sh --uefi out/rolling/tizen64-exp-rolling.x86_64-10.0.0.qcow2
```

For M10, swap `rolling` with `m10` and `--uefi` with `--bios`.

---

## Distrobox Helper

```bash
tizen64-box debian
tizen64-box alpine
tizen64-box arch
tizen64-box ubuntu
tizen64-box list
```

---

## Workflows & Docs

- [.github/workflows/release-qcow2.yml](.github/workflows/release-qcow2.yml) — unified RPM + VM image pipeline (QEMU/KVM, VMware, VirtualBox).
- [.github/workflows/release-live-iso.yml](.github/workflows/release-live-iso.yml) — bare-metal hybrid Live ISO (no installer).
- [.github/workflows/build-rpms.yml](.github/workflows/build-rpms.yml) — standalone RPM builder for single packages.
- [docs/implementation-plan.md](docs/implementation-plan.md) · [docs/rpm-build-deps.md](docs/rpm-build-deps.md) · [docs/tizen10-gaps.md](docs/tizen10-gaps.md) · [docs/tizen10-pkg-audit.md](docs/tizen10-pkg-audit.md) · [docs/exclusions.md](docs/exclusions.md)

## License

Build scripts, overlays, specs, and docs are `GPL-2.0-or-later` ([LICENSE](LICENSE)). Vendored `distrobox` scripts stay `GPL-3.0-only`. Built images keep each upstream package's own license.
