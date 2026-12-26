%global debug_package %{nil}

Name:           ModemManager
Version:        1.22.0
Release:        1%{?dist}
Summary:        Mobile broadband modem management service
License:        GPL-2.0-or-later AND LGPL-2.1-or-later
URL:            https://www.freedesktop.org/wiki/Software/ModemManager/
Source0:        https://gitlab.freedesktop.org/mobile-broadband/ModemManager/-/archive/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  dbus-1-devel
BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  libgudev-1_0-devel
BuildRequires:  libmbim-devel
BuildRequires:  libqmi-devel
BuildRequires:  libxslt-tools
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config
BuildRequires:  systemd-devel

Requires:       libmbim
Requires:       libqmi

%description
ModemManager is a DBus-activated daemon which controls mobile broadband (2G/3G/4G/5G)
devices and connections, integrating directly with NetworkManager.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against ModemManager.

%prep
%setup -q

%build
meson setup build \
    --prefix=/usr \
    --libdir=%{_libdir} \
    -Dintrospection=false \
    -Dvapi=false \
    -Dgtk_doc=false \
    -Dman=false \
    -Dbash_completion=false \
    -Dpolkit=no \
    -Dmbim=true \
    -Dqmi=true \
    -Dqrtr=false \
    -Dsystemdsystemunitdir=%{_unitdir} \
    -Dsystemd_suspend_resume=true \
    -Dudevdir=/usr/lib/udev
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%files
%license COPYING
%{_bindir}/mmcli
%{_sbindir}/ModemManager
%{_libdir}/libmm-glib.so.*
%{_libdir}/ModemManager
%{_unitdir}/ModemManager.service
%{_datadir}/dbus-1
%{_datadir}/icons
%{_datadir}/ModemManager
%{_datadir}/locale/*/LC_MESSAGES/ModemManager.mo
/etc/dbus-1/system.d/org.freedesktop.ModemManager1.conf
/usr/lib/udev

%files devel
%{_includedir}/ModemManager
%{_includedir}/libmm-glib
%{_libdir}/libmm-glib.so
%{_libdir}/pkgconfig/ModemManager.pc
%{_libdir}/pkgconfig/mm-glib.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.22.0-1
- Initial Wave 2B RPM spec for ModemManager.
