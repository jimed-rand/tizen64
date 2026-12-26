%global debug_package %{nil}

Name:           libmbim
Version:        1.30.0
Release:        1%{?dist}
Summary:        GLib-based library for MBIM protocol devices
License:        LGPL-2.0-or-later AND GPL-2.0-or-later
URL:            https://www.freedesktop.org/wiki/Software/libmbim/
Source0:        https://gitlab.freedesktop.org/mobile-broadband/libmbim/-/archive/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  libgudev-1_0-devel
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config

%description
libmbim is a glib-based library for talking to WWAN modems and devices which
speak the Mobile Interface Broadband Model (MBIM) protocol.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against libmbim.

%prep
%setup -q

%build
meson setup build --prefix=/usr --libdir=%{_libdir} -Dintrospection=false -Dgtk_doc=false -Dman=false -Dbash_completion=false
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%files
%{_bindir}/mbimcli
%{_bindir}/mbim-network
%{_libexecdir}/mbim-proxy
%{_libdir}/libmbim-glib.so.*

%files devel
%{_includedir}/libmbim-glib
%{_libdir}/libmbim-glib.so
%{_libdir}/pkgconfig/mbim-glib.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.30.0-1
- Initial Wave 2B RPM spec for libmbim.
