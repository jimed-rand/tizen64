# Tizen 10 Pure-Repo Gaps & Tizen64 Resolution Status

These were the verified discrepancies between the initial Tizen64 plan and official `download.tizen.org` Tizen 10 repositories. **No external distro repos are added** to target images; instead, Tizen64 closes gaps via Phase 2 neutral RPM builds served through the local build-time `tizen64-local` `rpm-md` repo (stripped at finalize time).

---

## Critical Phase 1 Blockers — Current Status

| # | Requirement in Plan | Live Repo Reality | Tizen64 Resolution | Status |
| :-: | :--- | :--- | :--- | :---: |
| **1** | **`gpgcheck=1`** | No `repomd.xml.asc` or `repomd.xml.key` exists in `repodata/` on any of the 4 upstream repos. | `gpgcheck=0` over **HTTPS** + pinned `repomd.xml` SHA-256 checksums in `sources.lock` verified by `scripts/verify-repos.sh`. | **Mitigated** |
| **2** | **`NetworkManager`** | Missing from both M10 and Rolling (only `connman 1.42-4` exists). | Added Wave 2B RPM specs: `libndp`, `jansson`, `libmbim`, `libqmi`, `ModemManager`, and **`NetworkManager`** (`nmcli`/`nmtui`/WWAN). | **Spec Added** |
| **3** | **GRUB2 (UEFI) + `plymouth` + `dracut`** | `grub2`, `plymouth`, and `dracut` all missing upstream. | Added native target **`grub2`** (`i386-pc` + `x86_64-efi`) and **`dracut`** RPM specs. `plymouth` intentionally dropped (CLI-only, pure kernel/systemd logs). | **Spec Added / Dropped** |
| **4** | **Broadest PC `x86_64` kernel** | Only `emulator-kernel` (`4.4.35-0` M10 / `6.18.67` Rolling). | Built **`kernel-tizen64 6.18.67-tizen64`** (+ `kernel-tizen64-headers`), Fedora-aligned config, **no SMACK**, replacing `emulator-kernel` on **both** Rolling and M10. | **Built (CI)** |
| **5** | **`xfs` root filesystem** | `xfsprogs` missing on both tracks. | Added **`xfsprogs`** RPM spec alongside `ext4`/`btrfs`. | **Spec Added** |

---

## High-Impact Non-Blocking Gaps — Current Status

| Area | Upstream Tizen 10 Reality | Tizen64 Resolution | Status |
| :--- | :--- | :--- | :---: |
| **Hardware firmware** | `linux-firmware` is `20141009-1` (~12 years old). | Built monolithic Ubuntu LTS-style **`linux-firmware 20261124`** RPM (`noarch`). | **Built (CI)** |
| **Audio** | `pipewire` missing on M10; `wireplumber` missing on both. | Rolling uses `pipewire 1.6.0-36`; M10 uses `pulseaudio 15.0-39`. `wireplumber` deferred until GUI/desktop audio session work. | **Partial / Deferred** |
| **Text editors (`vim` excluded)** | `nano`, `neovim`, `emacs`, `micro` missing. | Built **`nano 8.3`** (CI) and added **`micro 2.0.14`** spec. | **Closed** |
| **CLI tools** | `wget`, `git`, `pciutils`, `tree`, `traceroute`, `tmux`, `screen`, `htop`, `btop`, `ncdu`, `gptfdisk`, `fastfetch` missing. | Added RPM specs for **`wget`, `git`, `pciutils`, `tree`, `traceroute`, `tmux`, `screen`, `htop`, `ncdu`, `gptfdisk`, and `fastfetch`**. (`btop` skipped in favor of `htop`.) | **Spec Added** |
| **Snapshots** | `snapper` missing on both tracks. | Added **`snapper 0.12.0`** RPM spec alongside `btrfs-progs`. | **Spec Added** |
| **Alternative LSMs** | `apparmor` and `selinux` missing; only `smack 1.3.1` exists. | `kernel-tizen64` disables SMACK (`# CONFIG_SECURITY_SMACK is not set`) and drops `security=none smack=0` from `grub.cfg`. Alternative LSMs deferred. | **Deferred** |
| **Split SSH package** | No `openssh-server` subpackage. | Monolithic `openssh` installed on both tracks with `sshd` enabled + warning banner via `tizen-gnu-linux-compat`. | **Mitigated** |
| **Flatpak** | `flatpak` not packaged in Tizen 10. | Added **`appstream`**, **`ostree`**, **`xdg-dbus-proxy`**, and **`flatpak 1.16.0`** RPM specs (`./scripts/build-rpms.sh --track <track> flatpak-stack`) alongside `bubblewrap`, `fuse`, and `squashfs`. | **Spec Added** |
