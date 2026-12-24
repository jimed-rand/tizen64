%global debug_package %{nil}

Name:           libndp
Version:        1.9
Release:        1%{?dist}
Summary:        Library for Neighbor Discovery Protocol
License:        LGPL-2.1-or-later
URL:            http://libndp.org/
Source0:        http://libndp.org/files/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make

%description
libndp provides a wrapper for IPv6 Neighbor Discovery Protocol (NDP) and the
ndptool utility, used by NetworkManager.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against libndp.

%prep
%setup -q

%build
%configure --disable-static
%make_build

%install
%make_install
rm -f %{buildroot}%{_libdir}/*.la

%files
%license COPYING
%{_bindir}/ndptool
%{_libdir}/libndp.so.*

%files devel
%{_includedir}/ndp.h
%{_libdir}/libndp.so
%{_libdir}/pkgconfig/libndp.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.9-1
- Initial Wave 2B RPM spec for libndp.
