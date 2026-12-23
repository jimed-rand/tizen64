# Tizen 10 Package & Repository Audit (Phase 0)

> **Audited:** 2026-12-23 against live `download.tizen.org` metadata
> **Scope:** `x86_64` + `noarch` RPMs only (**100% pure Tizen**, zero external repos)

---

## 1. Verified Repository URLs

> **Important:** Directory casing on `download.tizen.org` is **uppercase `TIZEN/`** (lowercase `tizen/` returns empty/404).

### Track 1 — Tizen 10.0 Milestone
| Repo | URL | Latest Pinned Build | `x86_64`+`noarch` RPMs |
| :--- | :--- | :--- | ---: |
| **Base** | `https://download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/Tizen-10.0-Base/latest/repos/standard/packages/` | `tizen-10.0-base_20260514.091347` | 586 |
| **Unified** | `https://download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/Tizen-10.0-Unified/latest/repos/standard/packages/` | `tizen-10.0-unified_20260727.030233` | 3,278 |
| **Combined** | — | — | **3,864** |

### Track 2 — Tizen Rolling Snapshot
| Repo | URL | Latest Pinned Build | `x86_64`+`noarch` RPMs |
| :--- | :--- | :--- | ---: |
| **Base** | `https://download.tizen.org/snapshots/TIZEN/Tizen/Tizen-Base/latest/repos/standard/packages/` | `tizen-base_20261221.083315` | 624 |
| **Unified** | `https://download.tizen.org/snapshots/TIZEN/Tizen/Tizen-Unified/latest/repos/standard/packages/` | `tizen-unified_20261222.121822` | 3,170 |
| **Combined** | — | — | **3,794** |

### Other Observed Repos (Not Included Above)
- `Tizen-10.0-Unified/latest/repos/emulator/packages/` (also has `x86_64`, `repodata/patterns.xml`, `repodata/group.xml`)
- `snapshots/TIZEN/Tizen-10.0/` and `snapshots/TIZEN/Tizen-10.0-MR/` (10.0 maintenance/snapshot branches)

---

## 2. GPG Signing & Metadata Check

| Check | Result |
| :--- | :--- |
| `repomd.xml.asc` in `repodata/` | **ABSENT** on all 4 repos |
| `repomd.xml.key` in `repodata/` | **ABSENT** on all 4 repos |
| `<repomd>` signature tags | None (SHA-256 checksums only over HTTPS) |
| `gpg2` / `gpgme` packages in repos | Present (`gpg2 2.4.3-0`, `gpgme 1.23.1-0`) |

> **Impact:** `gpgcheck=1` **cannot** be satisfied via repo-level `repomd.xml.asc`/`repomd.xml.key` from `download.tizen.org`. See [tizen10-gaps.md](./tizen10-gaps.md).

---

## 3. Package Presence Matrix (`x86_64` + `noarch`)

### Kernel & Firmware
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `kernel` / `kernel-longterm` / `kernel-default` | **MISSING** | **MISSING** | No generic PC kernel RPMs exist |
| `emulator-kernel` | `4.4.35-0` | **`6.18.67.tizen-0`** | Only prebuilt kernel in repos; huge gap between M10 (4.4) and Rolling (6.18) |
| `linux-firmware` | `20141009-1` | `20141009-1` | **2014 snapshot (~12 years old)** — likely missing modern Wi-Fi/GPU/audio firmware |
| `linux-firmware-ivi` | `20141009-1` | `20141009-1` | Same 2014 snapshot |
| `bluetooth-firmware-bcm*` | `0.10.0-1` | `0.10.0-1` | Broadcom BT firmware (incl. rpi3/exynos/artik variants) |
| `intel-movidius-firmware-*` | `784-0` | `784-0` | Not general PC Wi-Fi/GPU firmware |

### Bootloader, Splash & Initramfs
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `grub2` | **MISSING** | **MISSING** | Blocker for locked GRUB2 UEFI decision |
| `systemd-boot` | **MISSING** | **`244-0`** | Available on Rolling only |
| `plymouth` | **MISSING** | **MISSING** | Blocker for Plymouth text mode decision |
| `dracut` | **MISSING** | **MISSING** | Tizen uses `initrd` instead |
| `initrd` | `2.2-1` | `2.6-1` | Native Tizen initrd tooling |
| `shim` / `mokutil` / `efibootmgr` | **MISSING** | **MISSING** | No Secure Boot / EFI bootmgr packages |

### Networking & Audio
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `NetworkManager` | **MISSING** | **MISSING** | **Blocker** for mandatory NetworkManager decision |
| `connman` | `1.42-4` | `1.42-4` | Tizen's only network manager (+ wireguard/openvpn/ipsec plugins) |
| `wpa_supplicant` | `2.10-2` | `2.10-2` | Present |
| `bluez` | `5.79-1` | `5.79-1` | Present |
| `iproute2` | `5.5.0-1.12` | `5.5.0-2.17` | Present |
| `pipewire` | **MISSING** | **`1.6.0-36`** | Rolling has PipeWire (`pipewire-libs`, `pipewire-utils`, `pipewire-gstreamer`, `pipewire-modules-*`) |
| `wireplumber` | **MISSING** | **MISSING** | Not packaged on either track |
| `pulseaudio` | `15.0-39` | `15.0-50` | Present on both tracks (+ `pulseaudio-utils`, `pulseaudio-module-bluetooth`) |
| `alsa-utils` | `1.2.12-3.1` | `1.2.12-*` | Present |

### Security / LSM
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `smack` / `libsmack` | `1.3.1-1.21` | `1.3.1-2.45` | Only LSM packaged in Tizen 10 |
| `apparmor` / `libapparmor` | **MISSING** | **MISSING** | Cannot evaluate natively in Tizen 10 |
| `selinux` / `libselinux` | **MISSING** | **MISSING** | Cannot evaluate natively in Tizen 10 |

### Filesystems & Disk Tools
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `xfsprogs` | **MISSING** | **MISSING** | Triggers `ext4` fallback from locked design |
| `e2fsprogs` | `1.46.0-1.25` | `1.46.0-3.25` | Present on both |
| `btrfs-progs` | `4.16.1-0` | **`7.0-1`** | Present on both |
| `snapper` | **MISSING** | **MISSING** | No Snapper in Tizen 10 |
| `dosfstools` | `4.2-0` | `4.2-0` | Present (`mkfs.vfat` for ESP) |
| `parted` | `3.6-1` | `3.6-1` | Present |
| `gptfdisk` (`gdisk`) | **MISSING** | **MISSING** | Use `parted` instead |
| `cryptsetup` | `2.6.1-1` | `2.6.1-1` | Present |

### Core GNU/Linux CLI UX & SSH
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `bash` | `3.2.57-1.1` | `3.2.57-3.1` | Old GPLv2 bash 3.2 |
| `coreutils` | `6.9-15.11` | `6.9-20.1` | Old GPLv2 coreutils 6.9 (`coreutils-gnu` on Rolling) |
| `sudo` | `1.9.15p5-0` | `1.9.17p2-0` | Present |
| `openssh` | `7.7p1-0` | **`10.6p2-0`** | Single package (no split `openssh-server` RPM) |
| `less` | `668-1.1` | `685-3.1` | Present |
| `curl` | `8.11.0-2.1` | `8.23.0-1.1` | Present |
| `wget` | **MISSING** | **MISSING** | Use `curl` |
| `git` | **MISSING** | **MISSING** | Gap |
| `pciutils` | **MISSING** | **MISSING** | Gap |
| `usbutils` | `013-0` | `013-0` | Present |
| `util-linux` | `2.39.3-3.7` | `2.41.2-4.16` | Present |
| `tar`, `gzip`, `bzip2`, `xz`, `zstd`, `unzip`, `zip` | All present | All present | Complete archive suite |
| `rsync` | `3.2.7-0` | `3.4.1-1` | Present |
| `jq` | `1.7.1-0` | `1.8.2-1` | Present |
| `file`, `which`, `procps-ng`, `lsof`, `strace`, `tcpdump`, `net-tools` | All present | All present | Solid debugging/admin set |
| `man-db`, `info` | Present | Present | Present |
| `diffutils`, `patch`, `make`, `gcc`, `python3`, `perl` | All present | All present | Dev/script tooling present |
| `toybox` | `0.6.0-1` | `0.8.14-33.3` | Provides extra CLI utilities |
| `tree`, `traceroute`, `tmux`, `screen`, `htop`, `btop`, `ncdu` | **MISSING** | **MISSING** | Gaps |
| `vim` | `9.1.1557-1.1` | `9.1.1918-3.1` | Present (excluded by design) |
| `nano`, `neovim`, `emacs`, `micro` | **MISSING** | **MISSING** | Only `ed` (`1.19` / `1.22.3`) remains if `vim` is excluded |

### User-Space App Delivery & System Base
| Package | M10 Milestone | Rolling Snapshot | Notes |
| :--- | :--- | :--- | :--- |
| `systemd` | `244-0` | `244-0` | Present |
| `zypper` / `libzypp` / `rpm` | `1.14.38` / `17.23.7` / `4.14.1.1` | Same `zypper`, newer `rpm` rel | Pure `zypper` + `rpm` stack ready |
| `flatpak` | **MISSING** | **MISSING** | `bubblewrap 0.7.0`, `fuse 2.9.9`, `squashfs 4.4` are present |
| `mesa` / `libdrm` | `24.3.4-0` / `2.4.124-1.1` | Present | Open-source DRM/Mesa stack exists |
