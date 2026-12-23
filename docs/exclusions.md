# Tizen64 Experimental — Exclusion List (Phase 0 Draft)

This file tracks packages and `systemd` units excluded from the **minimal, Samsung-free, CLI-only** Tizen 10 rootfs.

## 1. Explicit User-Requested Exclusions
- **GUI / Desktop / Display stack:** Do not install `efl`, `enlightenment`, `wayland-*`, `xorg*`, `mesa` GUI frontends, or any profile UI packages.
- **Editor:** `vim`, `vim-data` *(excluded per Q14 — note that `nano`/`micro`/`neovim` are not in Tizen 10 repos, leaving `ed` only)*.

## 2. Appliance / Non-PC Profile Packages (Omit at Build Time)
- `tizen-release-profile_tv`
- `tizen-release-profile_mobile`
- `tizen-release-profile_wearable`
- `tizen-release-profile_ivi`
- `bluez-profile_tv`, `bluez-profile_wearable`, `bluez-plugin-robot`
- `connman-extension-tv`, `connman-extension-ivi`, `connman-profile_robot`
- `wpa_supplicant-extension-TM1`, `wpa_supplicant-extension-TM2`, `wpa_supplicant-profile_robot`
- `efl-misc-profile_*`, `efl-modules-profile_*`, `efl-theme-tizen-*`
- `capi-telephony*` (telephony stack unneeded on PC/server CLI baseline)
- `bluetooth-firmware-bcm-artik`, `bluetooth-firmware-bcm-exynos3250`, `bluetooth-firmware-bcm-exynos7270`, `bluetooth-firmware-bcm-rpi3` (ARM/board-specific firmware)
- `intel-movidius-firmware-*` (VPU-specific firmware)

## 3. Samsung / Consumer Services (Mask Only If Pulled as Dependencies)
- Any Samsung-specific daemon, watchdog, kiosk launcher, or Tizen consumer app-framework unit pulled transitively by `systemd` or `tizen-release` will be logged during the first Phase 1 `zypper`/`kiwi-ng` dry run and added here.
- **SMACK enforcement:** Disabled at boot via kernel command line (`lsm=...` / `security=` omitting `smack`, or `smack=0` verified against Tizen's kernel config).
