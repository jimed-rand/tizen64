# Tizen64 RPM Build Order & Dependencies

This document records the verified build order, required host/container build dependencies, and spec quirks discovered during the local audit inside `openSUSE-Packaging` (`openSUSE Tumbleweed`). Use this before updating any spec or rebuilding the CI container.

## 1. Local Build Order (Internal RPM Dependencies)

Build and install (`sudo rpm -Uvh --force out/rpms/rolling/<pkg>-*.rpm`) in this order so downstream specs find matching headers and `.pc` files:

### Wave 2B — Networking & Boot
1. `libndp` (`libndp-devel`)
2. `jansson` (`jansson-devel`)
3. `libmbim` (`libmbim-devel`)
4. `libqmi` (`libqmi-devel`)
5. `ModemManager` (`ModemManager-devel`) — requires `libmbim-devel`, `libqmi-devel`
6. `NetworkManager` — requires `libndp-devel`, `jansson-devel`, `ModemManager-devel`
7. `grub2`
8. `dracut`

### VM Guest Agents
- `qemu-guest-agent` (standalone)
- `virtualbox-guest-additions` (standalone, `noarch`)
- `open-vm-tools` + `open-vm-tools-desktop` (standalone)

### Flatpak Stack
1. `xdg-dbus-proxy`
2. `appstream` (`appstream-devel`, includes bundled `libxmlb`)
3. `ostree` (`ostree-devel`)
4. `flatpak` — requires `xdg-dbus-proxy`, `appstream-devel`, `ostree-devel` (includes `%post` Flathub remote registration)

### Standalone CLI Tools
- `snapper`

## 2. Host / Container `BuildRequires` (openSUSE Tumbleweed)

| Package | Extra Build Dependencies Needed |
| :--- | :--- |
| `ModemManager` | `dbus-1-devel`, `glib2-devel`, `libgudev-1_0-devel`, `libxslt-tools`, `meson`, `ninja`, `systemd-devel` |
| `NetworkManager` | `libgnutls-devel`, `libnl3-devel`, `libuuid-devel`, `mobile-broadband-provider-info`, `newt-devel`, `readline-devel` |
| `appstream` | `docbook-xsl-stylesheets`, `gperf`, `itstool`, `libxslt-tools`, `libyaml-devel` |
| `ostree` | `bison`, `e2fsprogs-devel`, `fuse3-devel`, `libarchive-devel`, `libgpgme-devel`, `xz-devel` |
| `flatpak` | `libseccomp-devel`, `polkit-devel`, `python3-pyparsing` |
| `open-vm-tools` | `autoconf`, `automake`, `gcc-c++`, `libcurl-devel`, `libmspack-devel`, `libopenssl-devel`, `libtirpc-devel`, `libtool`, `libxml2-devel`, `rpcgen` |
| `qemu-guest-agent` | `glib2-devel`, `meson`, `ninja`, `python3`, `python3-distlib` |

## 3. Verified Spec Quirks & Fixes

- **`libndp`**: `Source0` uses `http://` (matched by `https?://` in `scripts/build-rpms.sh`).
- **`libmbim` / `libqmi` / `ModemManager`**: build with `-Dbash_completion=false`.
- **`open-vm-tools`** (GCC 16 + GLib 2.78+):
  - `CFLAGS` includes `-std=gnu17 -Wno-error=discarded-qualifiers`.
  - `%prep` patches `open-vm-tools/lib/rpcChannel/glib_stubs.c` (`void g_free(void *p)` → `void (g_free)(void *p)`) so GLib's `g_free` macro does not expand on the function definition.
  - `%files` drops `%{_sbindir}/*` and includes `/etc/pam.d/vmtoolsd`, `/lib/udev/rules.d/99-vmware-scsi-udev.rules`, `%{_includedir}/libDeployPkg`, and `%{_includedir}/vmGuestLib`.
- **`NetworkManager`**: build with `-Dppp=false` and `-Dnmtui=true` (requires `newt-devel` and `mobile-broadband-provider-info`).
- **`appstream`**: requires `docbook-xsl-stylesheets` even with `-Ddocs=false`; bundles `libxmlb` (`xb-tool`, `libxmlb.so.*`, `libxmlb-2`, `xmlb.pc`).
- **`ostree`**: absolute symlink warning on `/etc/grub.d/15_ostree -> /usr/libexec/libostree/grub2-15_ostree` is benign.
- **`flatpak`**: uses `-Dgir=disabled` (not `-Dintrospection=disabled`), drops `%{_sysconfdir}/xdg/autostart/flatpak*`, and registers Flathub in `%post` (non-fatal when offline).

## 4. Wave 2C — Core Stack Refresh (Specs Adapted for Tizen 10 & Rolling)

Tracked in [implementation-plan.md](implementation-plan.md) with specs adapted from openSUSE Factory (`src.opensuse.org/pool/`) to use Tizen package names (`dbus`, `libacl`, `libmount`, `libblkid`, `libkmod`, `libarchive`, `libcurl`, `libsolv-tools`, `augeas-libs`, `gpg2`, `gawk`, `grep`), native `/etc` paths, SMACK disabled, and direct upstream HTTPS `Source*` URLs. Build order:

1. `rpm` (`4.20.1`) — `Source0` + `Source1` (`libpgpr-1.3`), `/var/lib/rpm` with `NDB` + `bdb_ro`, no SELinux/IMA/fapolicyd/`rpm-config-SUSE`/`fillup`.
2. `libzypp` (`17.38.19`) — `zchunk` and `libproxy` disabled, `CLASSIC_RPMTRANS` default, `/etc/zypp/zypp.conf`, `Requires: libcurl, libsolv-tools, rpm`.
3. `zypper` (`1.14.103`) — requires `libzypp-devel >= 17.38.0` (`libzypp-tui-devel`), `augeas-libs`, `/etc/logrotate.d`, `ctest` gated behind `--with tests`.
4. `systemd` (`262.2`) — trimmed with `with_bootstrap 1` while keeping `blkid`, `kmod` (`80-drivers.rules`, `systemd-modules-load`, `kmod-static-nodes`), `hwdb`, `vconsole`, and `localed` enabled; `-Dsmack=false -Dseccomp=disabled -Dlibidn2=disabled -Ddns-over-tls=false`; Tizen PAM stack (`/etc/pam.d/systemd-{user,run0}` without `pam_selinux.so` / `common-session`); no `Conflicts: filesystem < 11.5`.

| Package | Extra Host / Container Build Dependencies (openSUSE Tumbleweed) |
| :--- | :--- |
| `rpm` | `cmake`, `file-devel`, `libacl-devel`, `libarchive-devel`, `libbz2-devel`, `libcap-devel`, `libdw-devel`, `libelf-devel`, `libgcrypt-devel`, `lua-devel`, `popt-devel`, `xz-devel`, `libzstd-devel` |
| `libzypp` | `cmake`, `gcc-c++`, `gettext-tools`, `glib2-devel`, `libboost_headers-devel`, `libboost_program_options-devel`, `libboost_test-devel`, `libboost_thread-devel`, `libbz2-devel`, `libcurl-devel`, `libgpgme-devel`, `libsigc++2-devel`, `libsolv-devel-static`, `libsolv-tools-base`, `libxml2-devel`, `libzstd-devel`, `readline-devel`, `rpm-devel`, `rubygem(asciidoctor)`, `xz-devel`, `yaml-cpp-devel` |
| `zypper` | `augeas-devel`, `cmake`, `gcc-c++`, `gettext-tools`, `libboost_headers-devel`, `libxml2-devel`, `libzypp-devel`, `libzypp-tui-devel`, `readline-devel`, `rubygem(asciidoctor)` |
| `systemd` | `fdupes`, `gperf`, `libacl-devel`, `libblkid-devel`, `libkmod-devel`, `libmount-devel`, `libzstd-devel`, `meson`, `pam-devel`, `python3-Jinja2`, `systemd-rpm-macros`, `xz-devel` |
