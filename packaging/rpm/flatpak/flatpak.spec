%global debug_package %{nil}

Name:           flatpak
Version:        1.16.0
Release:        1%{?dist}
Summary:        Application sandboxing and distribution framework for Linux
License:        LGPL-2.1-or-later
URL:            https://flatpak.org/
Source0:        https://github.com/flatpak/flatpak/releases/download/%{version}/%{name}-%{version}.tar.xz

BuildRequires:  appstream-devel
BuildRequires:  bison
BuildRequires:  bubblewrap
BuildRequires:  fuse3-devel
BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  libarchive-devel
BuildRequires:  libcurl-devel
BuildRequires:  libgpgme-devel
BuildRequires:  libseccomp-devel
BuildRequires:  libxml2-devel
BuildRequires:  libzstd-devel
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  ostree-devel
BuildRequires:  pkgconf-pkg-config
BuildRequires:  python3
BuildRequires:  python3-pyparsing
BuildRequires:  systemd-devel
BuildRequires:  xdg-dbus-proxy

Requires:       appstream
Requires:       bubblewrap
Requires:       ostree
Requires:       xdg-dbus-proxy

%description
Flatpak is a system for building, distributing, and running sandboxed desktop
and CLI applications on Linux, packaged with its deep dependencies (appstream,
ostree, xdg-dbus-proxy) for Tizen64.

%prep
%setup -q

%build
meson setup build \
    --prefix=/usr \
    --libdir=%{_libdir} \
    --sysconfdir=/etc \
    --localstatedir=/var \
    -Ddocbook_docs=disabled \
    -Dgtkdoc=disabled \
    -Dman=disabled \
    -Dgir=disabled \
    -Dtests=false \
    -Dsystem_bubblewrap=/usr/bin/bwrap \
    -Dsystem_dbus_proxy=/usr/bin/xdg-dbus-proxy \
    -Dsandboxed_triggers=false \
    -Dseccomp=enabled \
    -Dmalcontent=disabled \
    -Dselinux_module=disabled \
    -Dsystemd=enabled \
    -Dsystem_install_dir=/var/lib/flatpak
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%post
if [ -x %{_bindir}/flatpak ]; then
    %{_bindir}/flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || :
fi

%files
%license COPYING
%{_bindir}/flatpak
%{_bindir}/flatpak-bisect
%{_bindir}/flatpak-coredumpctl
%{_libexecdir}/flatpak-*
%{_libexecdir}/revokefs-fuse
%{_libdir}/libflatpak.so.*
%{_libdir}/libflatpak.so
%{_includedir}/flatpak
%{_libdir}/pkgconfig/flatpak.pc
%{_sysconfdir}/profile.d/flatpak*
/etc/dbus-1/system.d/org.freedesktop.Flatpak.SystemHelper.conf
%{_datadir}/dbus-1
%{_datadir}/polkit-1
%{_datadir}/locale/*/LC_MESSAGES/flatpak.mo
%{_datadir}/flatpak
%{_datadir}/bash-completion
%{_datadir}/fish
%{_datadir}/zsh
%{_prefix}/lib/systemd
%{_prefix}/lib/sysusers.d
%{_prefix}/lib/tmpfiles.d

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.16.0-1
- Initial Tizen64 RPM spec for Flatpak 1.16.0 (with appstream, ostree, xdg-dbus-proxy).
