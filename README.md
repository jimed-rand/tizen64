# Tizen64 (Tizen GNU/Linux — Experimental)

> **Disclaimer:** Tizen64 is an **unofficial, independent personal project**. It has **no affiliation, sponsorship, endorsement, or connection** with **Samsung Electronics** or the **Linux Foundation**. "Tizen" is a trademark of the Linux Foundation.

Tizen64 is a FOSS-focused, mutable, **CLI-first (no GUI)** `x86_64` distribution built **100% from official Tizen repositories** (`download.tizen.org`) — no openSUSE, Fedora, Debian, or third-party distro RPM repos mixed into the target image.

The idea is simple: Tizen usually ships locked down for TVs, watches, phones, or appliances. Tizen64 treats it like a normal **GNU/Linux** system you own — writable rootfs, SMACK turned off by default, `systemd` `multi-user.target`, clean `ssh` + `sudo`, and pre-wired container tooling (`docker-engine`, `distrobox`, `systemd-nspawn`) so you can spin up regular Linux distros as sub-images whenever you need tools Tizen doesn't package.

---

## Why Pure Tizen?

Every RPM inside the target rootfs comes strictly from `download.tizen.org`. An unpinned openSUSE Tumbleweed container is used **only on the host side** to run KIWI NG, GRUB2 installation, and (in Phase 2) manual `rpmbuild` builds for things like a custom `6.18 LTS` kernel, full upstream `linux-firmware`, and `nano`.

When Tizen's official repos are missing something (like `NetworkManager`, `grub2`, `xfsprogs`, or `nano`), we document it honestly in [docs/tizen10-gaps.md](docs/tizen10-gaps.md) instead of quietly pulling RPMs from another distro.

---

## Tracks

| Track | Role | Base Repos | Kernel | Audio | QEMU Boot Mode |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Rolling** (`tizen64-rolling-YYYYMMDD`) | Primary dev track | `snapshots/TIZEN/Tizen/` (`Base` + `Unified`) | `6.18.67` (custom `6.18 LTS` planned) | `pipewire` (enabled, `0` failed) | **UEFI primary** (hybrid BIOS+UEFI GRUB2) |
| **M10** (`tizen64-m10-v0.x`) | Frozen legacy-stable fallback | `releases/milestone/TIZEN/Tizen-10.0/` | `4.4.35` (optional `6.18 LTS` planned) | `pulseaudio` | **Legacy BIOS only** |

---

## What Works Right Now

Verified via headless QEMU/KVM smoke test ([scripts/smoke-test-qemu.sh](scripts/smoke-test-qemu.sh)) on Rolling (`6.18.67-x86_64`):

- **0 failed `systemd` units** (`systemctl --failed` → `0 loaded units listed.`) with **PipeWire enabled and running**
- **100% pure-Tizen `zypper` repos** (`download.tizen.org` only, pinned SHA-256 checksums in [sources.lock](sources.lock))
- **`connman`** working out of the box (runs as root with `--nodnsproxy`, D-Bus policy for `tizen`, static fallback `/etc/resolv.conf`)
- **`docker-engine`** pre-tuned (`overlay2`, `live-restore`, JSON log rotation) + `docker.service`/`docker.socket` aliases
- **`distrobox 1.8.2.5`** vendored in `/usr/local/bin/` + **`tizen64-box`** helper for Debian/Alpine/Arch/Ubuntu sub-images
- **`systemd-nspawn`** and **`/dev/fuse`** present for containers & AppImage prerequisites
- **OpenSSH** enabled with clear default-credential warning banners (`/etc/issue`, `/etc/issue.net`, `/etc/motd`)
- **`zypper dup` blocker** wrapper (`/usr/local/bin/zypper`) to stop Tizen's duplicate-reinstall bug

---

## Important Warnings

### Default Credentials (Local QEMU Only)
- User: **`tizen`** / password **`tizen`** (`sudo` enabled)
- Root: **`root`** / password **`tizen`**

`sshd` stays enabled for local QEMU bring-up and prints a warning banner on login. **Change both passwords with `passwd` before exposing a VM or machine to any network.**

### Don't Run `zypper dup`
On Tizen repos, `zypper dup` / `dist-upgrade` can falsely reinstall every identical package. Tizen64 ships a wrapper at `/usr/local/bin/zypper` that blocks it and reminds you to use **`zypper up`** (or replace the image with a newer pinned snapshot) instead.

### Upstream Repo Signing (`gpgcheck=0`)
None of the 4 official `download.tizen.org` `repodata/` directories ship `repomd.xml.asc` or `repomd.xml.key`. To avoid silent tampering or drift, Tizen64 uses HTTPS + pinned `repomd.xml` SHA-256 checksums verified by [scripts/verify-repos.sh](scripts/verify-repos.sh) against [sources.lock](sources.lock).

---

## Quick Start (Build & Boot Locally)

You'll need Linux with **Podman or Docker**, **QEMU/KVM**, and **`qemu-img`** installed.

```bash
# 1. Verify pinned Tizen repo checksums
./scripts/verify-repos.sh all

# 2. Build the OCI builder container (openSUSE Tumbleweed + KIWI NG)
./scripts/build-container.sh

# 3. Prepare rootfs & create disk image (rolling or m10)
./scripts/build-kiwi.sh rolling
./scripts/build-kiwi.sh create-rolling

# 4. Apply shared overlay, SMACK scan, install GRUB2, convert to .qcow2
./scripts/finalize-hybrid-image.sh rolling

# 5. Run the automated headless QEMU/KVM smoke test
./scripts/smoke-test-qemu.sh --uefi out/rolling/tizen64-exp-rolling.x86_64-10.0.0.qcow2

# 6. Or boot interactively
./scripts/run-qemu.sh --uefi out/rolling/tizen64-exp-rolling.x86_64-10.0.0.qcow2
```

For **M10**, swap `rolling` with `m10` and `--uefi` with `--bios`.

You can also run `./scripts/build-kiwi.sh` with no arguments for an interactive menu.

---

## Using the Container Bridge (`tizen64-box` & Distrobox)

Once booted inside Tizen64:

```bash
tizen64-box debian     # create/enter Debian stable
tizen64-box alpine     # create/enter Alpine latest
tizen64-box arch       # create/enter Arch Linux
tizen64-box ubuntu     # create/enter Ubuntu LTS
tizen64-box list       # list existing boxes
```

Under the hood, it's just `distrobox` running on Tizen's `docker-engine` daemon with `overlay2`, log rotation, and `live-restore` already configured in `/etc/docker/daemon.json`.

---

## Repository Layout

```text
.
├── .github/workflows/release-qcow2.yml   # GitHub Actions workflow for qcow2 releases
├── Dockerfile                            # Host OCI builder (openSUSE Tumbleweed + KIWI NG)
├── sources.lock                          # Pinned Tizen URLs + repomd.xml SHA-256 checksums
├── kiwi/
│   ├── rolling/                          # Rolling snapshot KIWI config (kernel 6.18.67)
│   └── m10/                              # Tizen 10.0 Milestone KIWI config (kernel 4.4.35)
├── overlay/tizen-gnu-linux/              # Shared overlay (used by KIWI now, MIC later)
│   ├── etc/                              # systemd drop-ins, sshd banner, docker, connman, os-release
│   └── usr/local/bin/                    # zypper wrapper, tizen64-box, vendored distrobox
├── scripts/
│   ├── verify-repos.sh                   # Verify or --bump sources.lock checksums
│   ├── build-container.sh                # Build the OCI builder image
│   ├── build-kiwi.sh                     # Interactive/CLI KIWI builder
│   ├── finalize-hybrid-image.sh          # Apply overlay, SMACK scan, GRUB2, qcow2 conversion
│   ├── scan-smack.sh                     # Scan rootfs for SMACK mount/xattr assumptions
│   ├── run-qemu.sh                       # Boot qcow2 in QEMU/KVM (--uefi / --bios)
│   └── smoke-test-qemu.sh                # Headless serial expect test (7 assertions)
└── docs/
    ├── implementation-plan.md            # Locked v3 implementation plan & roadmap
    ├── tizen10-pkg-audit.md              # Package audit across official Tizen repos
    ├── tizen10-gaps.md                   # Honest list of pure-Tizen gaps
    └── exclusions.md                     # Excluded appliance/GUI/profile packages
```

---

## Automated Releases (GitHub Actions)

[.github/workflows/release-qcow2.yml](.github/workflows/release-qcow2.yml) builds, finalizes, `zstd`-compresses, checksums (`.sha256`), and publishes `.qcow2.zst` images to GitHub Releases.

- **Manual trigger:** Go to **Actions → Release qcow2 Images → Run workflow** and pick `rolling`, `m10`, or `both`.
- **Tag trigger:** Push a tag matching `rolling-*`, `m10-*`, or `v*`.

---

## Roadmap

See [docs/implementation-plan.md](docs/implementation-plan.md) for the full locked v3 plan:

- **Phase 1 (almost done):** Rolling is verified 7/7 PASS with `0` failed units and PipeWire enabled. Remaining: verify `pulseaudio` on M10 and document `docker-engine` behavior on M10's `4.4.35` kernel.
- **Phase 2:** Dedicated `rpmbuild` stage inside the builder container for custom **`6.18 LTS` kernel + headers**, full upstream **`linux-firmware`**, **`nano`**, and **`tizen-gnu-linux-compat`** RPM; plus official **MIC** builds with a KIWI-vs-MIC parity diff report and **GBS**.
- **Phase 3:** Port a bare-metal CLI installer to produce a **bootable hybrid ISO** (e.g., for testing on the ADVAN 1405).

---

## License

This project's build scripts, overlays, and documentation are licensed under the **GNU General Public License v2.0 or later (`GPL-2.0-or-later`)** — see [LICENSE](LICENSE) for the full text.

Vendored `distrobox` scripts in `overlay/tizen-gnu-linux/usr/local/bin/distrobox*` remain under their upstream license (GPL-3.0-only). Built OS images contain packages distributed under their respective upstream open-source licenses from `download.tizen.org`.

Again: **Tizen64 is an unofficial personal project with no connection to Samsung Electronics or the Linux Foundation.**
