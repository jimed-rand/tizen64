%global debug_package %{nil}

Name:           libqmi
Version:        1.34.0
Release:        1%{?dist}
Summary:        GLib-based library for QMI protocol devices
License:        LGPL-2.0-or-later AND GPL-2.0-or-later
URL:            https://www.freedesktop.org/wiki/Software/libqmi/
Source0:        https://gitlab.freedesktop.org/mobile-broadband/libqmi/-/archive/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  libgudev-1_0-devel
BuildRequires:  libmbim-devel
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config

%description
libqmi is a glib-based library for talking to WWAN modems and devices which
speak the Qualcomm MSM Interface (QMI) protocol.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against libqmi.

%prep
%setup -q

%build
meson setup build --prefix=/usr --libdir=%{_libdir} -Dintrospection=false -Dgtk_doc=false -Dman=false -Dqrtr=false -Dmbim_qmux=true -Dbash_completion=false
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%files
%{_bindir}/qmicli
%{_bindir}/qmi-network
%{_bindir}/qmi-firmware-update
%{_libexecdir}/qmi-proxy
%{_libdir}/libqmi-glib.so.*

%files devel
%{_includedir}/libqmi-glib
%{_libdir}/libqmi-glib.so
%{_libdir}/pkgconfig/qmi-glib.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.34.0-1
- Initial Wave 2B RPM spec for libqmi.
