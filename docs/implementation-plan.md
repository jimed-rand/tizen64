# Tizen64 Experimental Implementation Plan (100% Pure Tizen — CLI/Server Edition)

> **Project Name:** **Tizen64 (Experimental — Pure Tizen Track)**

> **Status:** Locked v3 (updated from 20-question next-plan review, Dec 2026)

> **Canonical Path:** `$HOME/Git/tizen64/docs/implementation-plan.md` *(mirrored to `$HOME/tizen64-implementation-plan.md`)*

> **Target:** Unofficial, FOSS-focused, mutable, **CLI-first (no GUI)** `x86_64` PC/server-like distribution built **100% from official Tizen repositories** (`download.tizen.org`) with **"Tizen GNU/Linux"** compatibility — **QEMU/KVM only**, zero external distro repos.

> **Tracks:** **Rolling Snapshot** (primary dev, `tizen64-rolling-YYYYMMDD`, `kernel 6.18.67` -> custom `6.18 LTS`) + **Tizen 10.0 Milestone (`m10`)** (frozen legacy-stable fallback, `tizen64-m10-v0.x`, `kernel 4.4.35` + optional custom `6.18 LTS` variant) — future `tizen11/` track once official URLs + bootable kernel/`systemd` exist.

> **Priority:** Stability, pure-Tizen reproducibility, clean single-builder parity (KIWI-accelerated vs. official MIC/GBS), zero failed `systemd` units, and documented gaps with no silent hacks.

---

## 1. Vision & Core Principles

1. **100% Pure Tizen Repositories (No External Repos):** Every target rootfs RPM comes exclusively from official **Tizen** repositories on `download.tizen.org`. No openSUSE Slowroll/Tumbleweed, no external OBS `devel:` repos, and no third-party distro RPM repos. *(The OCI builder container uses **unpinned rolling openSUSE Tumbleweed** strictly for host tooling and manual neutral `rpmbuild` builds.)*
2. **CLI-First GNU/Linux UX ("Tizen GNU/Linux" Philosophy):** Not just a compatibility layer — a philosophy to lift Tizen userland limitations so users can run Tizen anywhere like a normal GNU/Linux distribution. Standard FHS layout, `systemd` `multi-user.target`, writable rootfs, `tizen`/`tizen` (`sudo`) + `root` recovery login, `sshd` enabled with explicit default-credential login warning banner, and a shared `overlay/tizen-gnu-linux/` directory (later packaged as RPM).
3. **Free Software & Samsung-Free First:** Strip Samsung-proprietary services, consumer/TV/mobile/wearable/kiosk daemons. Redistributable firmware is allowed; custom `linux-firmware` RPM packages the **full upstream `linux-firmware` tree** of redistributable blobs.
4. **User Freedom & Container-Bridge Role:** Mutable, user-owned OS with **SMACK disabled** by default (no `smackfsroot=*` mount breakages). Positioned as a **server & container bridge** using **`docker-engine`** (pre-tuned defaults), **Distrobox** (POSIX shell in `/usr/local`), **`tizen64-box`** helper/templates for Debian/Alpine/Arch/Ubuntu sub-images, **`systemd-nspawn`**, and **AppImage** prerequisites (`fuse`/`squashfs`).
5. **QEMU/KVM Primary + Optional Modern VMware/VirtualBox Exports:** QEMU/KVM `.qcow2` remains the primary build output; optional modern **VMware** (`.vmdk` + HW v21 PVSCSI/vmxnet3 `.vmx`, no floppy) and **VirtualBox** (`.vdi` + ICH9/SATA/VMSVGA/virtio-net helper script, no floppy) exports are generated via [export-vm-images.sh](file:///home/jimedrand/Git/tizen64/scripts/export-vm-images.sh) now that `kernel-tizen64` includes guest drivers.

---

## 2. Repository & Integrity Policy (Pure Tizen Only)

| Track | Role | Naming / Version | Tizen Base | Boot Mode (QEMU/KVM) | Reproducibility |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Track 2 — Rolling** | **Primary dev track** | `tizen64-rolling-YYYYMMDD` | `download.tizen.org/snapshots/TIZEN/Tizen/` (`Tizen-Base` + `Tizen-Unified`) | **UEFI primary** (hybrid BIOS+UEFI GRUB2) | Pinned in `sources.lock` + `scripts/verify-repos.sh` |
| **Track 1 — M10 (`m10`)** | **Frozen legacy-stable fallback** | `tizen64-m10-v0.x` | `download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/` | **Legacy BIOS only** | Pinned in `sources.lock`; optional `6.18 LTS` kernel variant |
| **Future — Tizen 11** | New `tizen11/` track *(not yet active)* | TBD | Official Tizen 11 URLs + verified bootable kernel & `systemd` | UEFI primary | Do not upgrade Rolling in place |

**Repository & Upgrade Rules:**
* **Single-source constraint:** `zypper repos` inside both target images contains **only** `download.tizen.org` entries.
* **No GPG signatures upstream (`gpgcheck=0`):** Because none of the 4 `repodata/` directories ship `repomd.xml.asc` or `repomd.xml.key`, keep `gpgcheck=0` over HTTPS **and pin/verify `repomd.xml` SHA-256 checksums** via `sources.lock` + `scripts/verify-repos.sh` so tampered/corrupted metadata fails loudly.
* **`zypper dup` blocked:** `/usr/local/bin/zypper` wrapper blocks `dup` and `dist-upgrade` (which falsely reinstall identical RPMs on Tizen) and prints an explanation.
* **Sanctioned upgrades:** Both **image-based replacement / pinned lockfile snapshots** and **`zypper up` only** for minor updates within the pinned repo.
* **No cross-distro mixing:** Missing PC drivers, firmware, or CLI tools are documented in [tizen10-gaps.md](file:///home/jimedrand/Git/tizen64/docs/tizen10-gaps.md) or built manually as neutral RPMs rather than pulled from external repos.

---

## 3. Architecture & Component Matrix

| Layer | Choice | Stability Notes |
| :--- | :--- | :--- |
| **Base OS** | **Rolling** (primary) / **M10** (legacy-stable fallback) | M10 quirks strictly isolated in `m10/`. |
| **Kernel** | Rolling: `emulator-kernel 6.18.67` -> custom **`6.18 LTS`**; M10: `4.4.35-x86_64` (+ optional `6.18 LTS` variant) | Custom kernel forks `emulator-kernel`'s config, improved/expanded with normal GNU/Linux distro configs + headers for DKMS/containers/userland. |
| **Firmware** | Pure Tizen `linux-firmware` -> custom **full upstream `linux-firmware`** RPM (redistributable blobs) | Built manually via neutral `rpmbuild` stage inside the Tumbleweed OCI builder container. |
| **Init & LSM** | `systemd 244` (`multi-user.target`) + **SMACK disabled** | Automated build-time scan (`scripts/scan-smack.sh`) flags `smack*` options in units, `/etc/fstab`, and scripts. |
| **Compatibility Layer** | **`overlay/tizen-gnu-linux/`** shared directory overlay -> later `tizen-gnu-linux-compat` RPM | Owns: `systemd` aliases (`docker` -> `docker-engine`), `tmp.mount` no-SMACK drop-in, `/usr/local/bin/zypper` `dup` blocker, TTY defaults & `PATH` (`/usr/local/bin`), `/etc/os-release` Tizen GNU/Linux identity, `sudoers` & locale/timezone defaults, `connman` fixes, SSH warning banner, Docker daemon tuning, and `tizen64-box`. |
| **TTY & Console** | `getty@tty1.service` **and** `serial-getty@ttyS0.service` | Explicit `console=tty0 console=ttyS0,115200n8` ordering so neither GTK nor headless mode appears stuck. |
| **Networking** | **`connman 1.42-4` (locked)** | Runs as `root` with `--nodnsproxy`, D-Bus policy for `tizen`, `0755` perms on `connmand`/`connmanctl`, and fallback `/etc/resolv.conf`. |
| **Audio** | **M10:** `pulseaudio` · **Rolling:** `pipewire` | Fix socket/unit configs so audio daemons stay **enabled** with **`systemctl --failed` = 0**. |
| **Shell & Editors** | Minimal CLI (`vim` excluded); **`nano`** packaged manually via `rpmbuild`/`gbs` in next phase | `ed` + Distrobox cover the gap until the custom `nano` RPM lands. |
| **Users & SSH** | `tizen`/`tizen` (`sudo`) + `root` + `sshd` enabled (local QEMU) | Keep `root` + `tizen` SSH enabled with a clear **warning banner** (`/etc/issue`, `/etc/issue.net`, `/etc/motd`). |
| **Filesystems** | **`ext4`** root (`xfsprogs` absent) + `vfat` ESP + `swap` | Standard 32 GB GPT (`1 MB bios_grub` + `512 MB ESP` + `4 GB swap` + `~27.5 GB /`). |
| **Containers & Bridge** | Pre-tuned `docker-engine` (`overlay2`, log rotation, `live-restore`) + **Distrobox** + **`tizen64-box`** helper/templates + `systemd-nspawn` + AppImage prereqs (`fuse`/`squashfs`) | Templates for Debian, Alpine, Arch, and Ubuntu sub-images. Document `4.4.35` limits on M10. |
| **GUI / Desktop** | **None (CLI-only)** | No desktop environment or compositor on this branch. |

---

## 4. Build System Architecture (KIWI-Accelerated vs. Official MIC/GBS)

**Retired & Removed:**
* `tizen-builder/build-manual.sh` — **removed**
* `tizen64-builder/` — **removed**
* Kickstart Phase 3 plan — **replaced by MIC/GBS**
* VMware `.vmdk`/`.vmx` conversion — **removed**

**Supported Build Paths:**
1. **KIWI-Accelerated (Primary Rootfs Assembler):**
   * **KIWI NG** inside unpinned rolling **openSUSE Tumbleweed** OCI container handles **fast rootfs assembly only**.
   * One shared, idempotent finalizer script ([finalize-hybrid-image.sh](file:///home/jimedrand/Git/tizen64/scripts/finalize-hybrid-image.sh)) applies `overlay/tizen-gnu-linux/`, configures partitions/bootloader (**M10 = Legacy BIOS**, **Rolling = hybrid BIOS+UEFI**), runs SMACK scan, and writes `.qcow2`.
2. **Manual Neutral RPM Builds (`rpmbuild` stage):**
   * Dedicated `rpmbuild` stage inside the Tumbleweed OCI builder container for custom **`6.18 LTS` kernel + headers**, full upstream **`linux-firmware`**, **`nano`**, and **`tizen-gnu-linux-compat`**.
3. **Official Tizen Tooling (MIC first, then GBS — after Phase 1):**
   * Add **`mic`** for official Tizen image builds once all Phase 1 `[NY]` items are complete.
   * Automated KIWI-vs-MIC parity diff outputs a **diff report with an allowlist** for builder-specific artifacts (warns on drift).
   * Add **`gbs`** once packaging native boot/system/compat RPMs.

---

## 5. Phased Roadmap

> o = Done · ~ = In progress · NY = Not yet · x = Not implemented

### Phase 0 — Completed
- [o] Verified live `download.tizen.org` URLs, package matrices ([tizen10-pkg-audit.md](file:///home/jimedrand/Git/tizen64/docs/tizen10-pkg-audit.md)), gap log ([tizen10-gaps.md](file:///home/jimedrand/Git/tizen64/docs/tizen10-gaps.md)), and exclusions ([exclusions.md](file:///home/jimedrand/Git/tizen64/docs/exclusions.md)).

### Phase 1 — Core Stabilization (QEMU/KVM Only)
- [o] Remove `tizen-builder/`, `tizen64-builder/`, and all `.vmdk`/`.vmx` generation.
- [o] Reconcile plan documents into this single source of truth (**v3**).
- [o] Initialize git repository with `.gitignore` and versioning conventions (`tizen64-rolling-YYYYMMDD`, `tizen64-m10-v0.x`).
- [o] Add automated **SMACK mount/unit hygiene scan** (`scripts/scan-smack.sh` + wired into finalizer).
- [o] Add headless QEMU smoke-test script (`scripts/smoke-test-qemu.sh`) asserting: `0` failed `systemd` units, pure-Tizen `zypper repos`, `df -h`, `docker`, `connmanctl`, and `distrobox --version`.
- [o] Pin Rolling & M10 URLs and `repomd.xml` SHA-256 checksums in `sources.lock` with `scripts/verify-repos.sh` (supports verify + `--bump`).
- [o] Extract **"Tizen GNU/Linux"** compatibility layer into shared `overlay/tizen-gnu-linux/` applied by `finalize-hybrid-image.sh` (aliases, `tmp.mount` no-SMACK drop-in, `zypper dup` blocker, TTY/PATH defaults, `/etc/os-release`, `sudoers`/locale/timezone, `connman`, pre-tuned `docker-engine`, vendored `distrobox 1.8.2.5`, `tizen64-box` helper, SSH/login warning banner).
- [~] Verify `pipewire` on Rolling (`[o]` enabled, `0` failed units) and fix `pulseaudio` on M10 so audio stays enabled with `systemctl --failed` = `0`.
- [NY] Verify and document `docker-engine` (`overlay2`/cgroup/seccomp/live-restore) behavior and `4.4.35` limits on M10.
- [o] Stabilize Rolling on prebuilt `6.18.67` `emulator-kernel` (UEFI primary) with `0` failed units and pass `smoke-test-qemu.sh` (7/7 PASS, `distrobox: 1.8.2.5`).

### Phase 2 — Manual RPM Builds, Unified Repo Integration & Official MIC/GBS Parity
- [o] Add dedicated `rpmbuild` stage (`Dockerfile.rpmbuild` + `scripts/build-rpms.sh`) inside the Tumbleweed OCI builder container (supports `--track common|rolling|m10`).
- [o] Build custom **`6.18.67-tizen64` LTS kernel + headers** (`kernel-tizen64` **replaces** `emulator-kernel` on **both** `rolling` and `m10`; `# CONFIG_SECURITY_SMACK is not set`; single-entry `grub.cfg` with `security=none smack=0` removed; verified CI build `24M` + `1.6M` headers).
- [o] Build monolithic Ubuntu LTS-style upstream **`linux-firmware`** RPM (`20261124`, verified CI build).
- [o] Build **`nano`** RPM manually (verified CI build).
- [o] Convert `overlay/tizen-gnu-linux/` into native **`tizen-gnu-linux-compat`** RPM (verified CI build; replaces manual overlay copy in `finalize-hybrid-image.sh`).
- [o] Index built RPMs into a local priority-1 `rpm-md` repo (`scripts/build-local-repo.sh` using `createrepo_c`), wired into `kiwi/{rolling,m10}/config.xml` and `kickstart/{rolling,m10}.ks`, stripped from `/etc/zypp/repos.d/` at finalize time.
- [o] Unified CI workflow (`.github/workflows/release-qcow2.yml`) reusing cached common & per-track RPM artifacts and building both `rolling` and `m10`.
- [~] Per-track CLI gap RPM specs added (`htop`, `fastfetch`, `micro`, `git`, `wget`, `tmux`, `tree`, `pciutils`, `gptfdisk`, `ncdu`, `traceroute`, `xfsprogs`, `snapper`) — CI build verification pending.
- [~] Wave 2B default replacements: **`libndp`**, **`jansson`**, **`libmbim`**, **`libqmi`**, **`ModemManager`**, **`NetworkManager`**, and native target **`grub2`** specs added (`./scripts/build-rpms.sh --track <track> wave2b`) — wired into KIWI/MIC and unified CI workflow, build verification pending.
- [NY] Wave 2C core stack refresh (tracking openSUSE Tumbleweed versions; prefer adapting specs from OBS / `src.opensuse.org` for fastest turnaround):
  - **`systemd`** + init components (`systemd`, `udev`, `libsystemd0`, `systemd-sysvinit`/`systemd-networkd`/`systemd-resolved`, `dbus-broker` if desired) rebuilt via `rpmbuild` against Tizen64 glibc/kernel-headers with SMACK disabled (`-Dsmack=false`). Verify ABI compatibility with Tizen base daemons, `dracut` initramfs generation, and `systemctl --failed` = `0`.
  - **`rpm`** (+ `rpm-build`, `librpm`) and **`zypper`** (+ `libzypp`) rebuilt to match Tumbleweed's versions (`rpm 4.20.x` + matching `zypper`/`libzypp`) so the existing Tizen `rpm` database migrates cleanly (`rpmdb --rebuilddb`).
  - **`flatpak-flathub-repo`** (and OBS/`src.opensuse.org` spec imports for `appstream`, `ostree`, `flatpak` if needed) to pre-configure Flathub out of the box and save build/maintenance time.
  - Gate behind a dedicated local audit pass inside `openSUSE-Packaging` before wiring into KIWI/MIC/CI.
- [~] Add **`mic`** to the builder container and build matching `.qcow2` images for Rolling & M10 (`kickstart/{rolling,m10}.ks` added, MIC build pending).
- [o] Add automated post-build parity **diff report with allowlist** (`scripts/diff-kiwi-mic.sh` + `packaging/parity-allowlist.txt`).
- [NY] Add **`gbs`** for native boot/system/compat RPM packaging.

### Phase 3 — Bare-Metal Installer & Graduation Gate
- [NY] Port [`ubuntu-vanilla-build/scripts/cli-installer`](https://github.com/jimedranddotorg/ubuntu-vanilla-build/tree/main/scripts/cli-installer) to Tizen producing a **bootable hybrid ISO** for bare-metal testing (e.g., ADVAN 1405).
- [NY] **Graduation Criteria (All Required):**
  1. `systemctl --failed` = **`0`** on both tracks (with audio daemons enabled).
  2. Clean QEMU/KVM boot (M10 Legacy BIOS; Rolling UEFI).
  3. KIWI-accelerated + MIC build parity report verified.
  4. Working pre-tuned `docker-engine`, `systemd-nspawn`, AppImage prereqs, `distrobox --version`, and `tizen64-box`.
  5. Documented gaps with **zero silent hacks**.
  6. Bare-metal test via the ported Tizen CLI installer **hybrid ISO**.

### Phase 4 — Deferred
* Full **Tizen64** visual branding (`tizen64-release`, Plymouth/splash if ever desired).
* Separate `tizen11/` track when official Tizen 11 URLs + bootable kernel & `systemd` are verified.

---

## 6. Key Risks & Mitigations

| Risk | Impact | Mitigation |
| :--- | :--- | :--- |
| **No `repomd.xml.asc` (`gpgcheck=0`)** | Tampered/corrupted repo metadata | Pin/verify `repomd.xml` SHA-256 checksums via `sources.lock` + `scripts/verify-repos.sh` over HTTPS. |
| **SMACK assumptions in Tizen base units** | Boot failures like `tmp.mount` `smackfsroot=*` | Automated `scripts/scan-smack.sh` check during finalization. |
| **M10 `4.4.35` kernel age** | Limited BPF/cgroup/container/modern HW support | Isolate strictly inside `m10/`; document limits; optional `6.18 LTS` kernel variant; focus dev on Rolling. |
| **Upstream Rolling snapshot churn** | Surprise build breakage | Pin tested snapshot URLs + hashes in `sources.lock`; block `zypper dup`. |
| **Default `tizen`/`tizen` + `root` + `sshd`** | Weak credentials if exposed | Local QEMU bring-up only; clear login & SSH warning banners (`/etc/issue`, `/etc/issue.net`, `/etc/motd`). |
| **OBS lacks Tizen target** | No upstream custom kernel/firmware build infra | Manual neutral `rpmbuild` stage inside the Tumbleweed OCI builder container. |
