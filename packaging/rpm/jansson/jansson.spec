%global debug_package %{nil}

Name:           jansson
Version:        2.14.1
Release:        1%{?dist}
Summary:        C library for encoding, decoding, and manipulating JSON data
License:        MIT
URL:            https://github.com/akheron/jansson
Source0:        https://github.com/akheron/jansson/releases/download/v%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make

%description
Jansson is a C library for encoding, decoding, and manipulating JSON data, used
by NetworkManager.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against jansson.

%prep
%setup -q

%build
%configure --disable-static
%make_build

%install
%make_install
rm -f %{buildroot}%{_libdir}/*.la

%files
%license LICENSE
%{_libdir}/libjansson.so.*

%files devel
%{_includedir}/jansson*.h
%{_libdir}/libjansson.so
%{_libdir}/pkgconfig/jansson.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.14.1-1
- Initial Wave 2B RPM spec for jansson.
