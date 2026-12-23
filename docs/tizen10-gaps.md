# Tizen 10 Pure-Repo Gaps & Phase 1 Blockers

These are verified discrepancies between the **locked Tizen64 Experimental plan** and what **official `download.tizen.org` Tizen 10 repositories** actually provide. Per design decision A3, **no external distro repos are added** to paper over these gaps.

---

## Critical Phase 1 Blockers (Need Explicit Decision Before Building)

| # | Requirement in Plan | Live Repo Reality | Recommended Pure-Tizen Path |
| :-: | :--- | :--- | :--- |
| **1** | **`gpgcheck=1` in Phase 1** | No `repomd.xml.asc` or `repomd.xml.key` exists in `repodata/` on any of the 4 repos. | Use `gpgcheck=0` over **HTTPS** with checksum verification in `repomd.xml` (and verify whether individual RPMs carry signatures during Phase 1). |
| **2** | **`NetworkManager` mandatory (no ConnMan)** | `NetworkManager` is **completely missing** from both M10 Milestone and Rolling Snapshot. Only `connman 1.42-4` exists. | Use **`connman` (`connmanctl`)** for the pure-Tizen experimental track — it is the only network manager on `download.tizen.org`. |
| **3** | **GRUB2 (UEFI) + `plymouth` + `dracut`** | **`grub2`**, **`plymouth`**, and **`dracut`** are all **missing** from both tracks. Rolling has `systemd-boot 244-0`; both have `initrd`. | Drop `plymouth` (pure kernel/systemd boot logs). For booting: **Track 2 (Rolling)** can test Tizen's native `systemd-boot`; or use the **builder container's host `grub2`** to write the EFI binary (keeping the target rootfs 100% Tizen) — confirm preference. |
| **4** | **Broadest PC `x86_64` kernel** | Only `emulator-kernel` exists: **`4.4.35-0`** on M10 Milestone, **`6.18.67.tizen-0`** on Rolling Snapshot. | M10's 4.4 kernel is too old for modern PC hardware (e.g., ADVAN 1405); Rolling's **6.18 kernel** is far more realistic for both dual-VM and bare-metal USB testing. |
| **5** | **`xfs` root filesystem** | `xfsprogs` is **missing** on both tracks. | Trigger the pre-approved **`ext4` fallback** (`e2fsprogs 1.46.0` is present on both tracks). |

---

## High-Impact Non-Blocking Gaps (Documented per A3)

| Area | Missing / Outdated in Pure Tizen 10 | Available Fallback in Tizen 10 |
| :--- | :--- | :--- |
| **Hardware firmware** | `linux-firmware` is **`20141009-1`** (~12 years old). Likely lacks modern Wi-Fi/GPU/audio firmware on **ADVAN 1405**. | Keep Tizen's packaged `linux-firmware` + `bluetooth-firmware-bcm*`; document bare-metal gaps honestly in Phase 2. |
| **Audio** | `pipewire` missing on M10 Milestone; `wireplumber` missing on both. | M10: `pulseaudio 15.0-39`. Rolling: `pipewire 1.6.0-36` (or `pulseaudio 15.0-50`). |
| **Text editors (with `vim` excluded)** | `nano`, `neovim`, `emacs`, `micro` are **all missing**. | Only **`ed`** (`1.19` / `1.22.3`) remains if `vim` is excluded — confirm whether to keep `vim` temporarily or ship `ed` only. |
| **CLI tools** | `wget`, `git`, `pciutils`, `tree`, `traceroute`, `tmux`, `screen`, `htop`, `btop`, `ncdu`, `gptfdisk` missing. | `curl`, `rsync`, `jq`, `usbutils`, `parted`, `iproute2`, `lsof`, `strace`, `tcpdump`, `net-tools`, `toybox`. |
| **Snapshots** | `snapper` missing on both tracks. | `btrfs-progs` exists (`4.16.1` M10 / `7.0` Rolling) for manual `btrfs subvolume snapshot`. |
| **Alternative LSMs** | `apparmor` and `selinux` are **both missing**. | Only `smack 1.3.1` exists in Tizen 10 (remains **disabled** by default per A21). |
| **Split SSH package** | No `openssh-server` subpackage exists. | Install monolithic **`openssh`** (`7.7p1` M10 / `10.6p2` Rolling) and enable `sshd`. |
| **Flatpak** | `flatpak` itself is not packaged in Tizen 10. | `bubblewrap 0.7.0`, `fuse 2.9.9`, `squashfs 4.4` are present (AppImage prerequisites partially met). |
