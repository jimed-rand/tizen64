%global debug_package %{nil}

Name:           NetworkManager
Version:        1.50.0
Release:        1%{?dist}
Summary:        Network connection manager and user applications (nmcli, nmtui)
License:        GPL-2.0-or-later AND LGPL-2.1-or-later
URL:            https://networkmanager.dev/
Source0:        https://gitlab.freedesktop.org/NetworkManager/NetworkManager/-/archive/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  dbus-1-devel
BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  libgnutls-devel
BuildRequires:  jansson-devel
BuildRequires:  libcurl-devel
BuildRequires:  libndp-devel
BuildRequires:  libnl3-devel
BuildRequires:  libpsl-devel
BuildRequires:  libuuid-devel
BuildRequires:  meson
BuildRequires:  ModemManager-devel
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config
BuildRequires:  python3
BuildRequires:  readline-devel
BuildRequires:  systemd-devel

Requires:       jansson
Requires:       libndp
Requires:       ModemManager

%description
NetworkManager is a system network service that manages network devices and
connections, providing nmcli, nmtui, and ModemManager WWAN integration for
Tizen64.

%prep
%setup -q

%build
meson setup build \
    --prefix=/usr \
    --libdir=%{_libdir} \
    --sysconfdir=/etc \
    --localstatedir=/var \
    -Ddocs=false \
    -Dintrospection=false \
    -Dvapi=false \
    -Dtests=no \
    -Dpolkit=false \
    -Dselinux=false \
    -Dlibaudit=no \
    -Dlibpsl=true \
    -Dcrypto=gnutls \
    -Dsession_tracking=systemd \
    -Dmodem_manager=true \
    -Dovs=false \
    -Dteamdctl=false \
    -Dwifi=true \
    -Dppp=false \
    -Dnmtui=true \
    -Dsystemdsystemunitdir=%{_unitdir} \
    -Dudev_dir=/usr/lib/udev
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%files
%license COPYING
%{_bindir}/nmcli
%{_bindir}/nmtui*
%{_bindir}/nm-online
%{_sbindir}/NetworkManager
%{_libexecdir}/nm-*
%{_libdir}/libnm.so.*
%{_libdir}/libnm.so
%{_libdir}/NetworkManager
%{_includedir}/libnm
%{_libdir}/pkgconfig/libnm.pc
%{_unitdir}/NetworkManager*
%{_unitdir}/nm-*
%{_datadir}/dbus-1
%{_datadir}/bash-completion
%{_datadir}/doc/NetworkManager
%{_datadir}/locale/*/LC_MESSAGES/NetworkManager.mo
%{_sysconfdir}/NetworkManager
/usr/lib/NetworkManager
/usr/lib/firewalld
/usr/lib/udev

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.50.0-1
- Initial Wave 2B RPM spec for NetworkManager (with ModemManager, libndp, jansson).
