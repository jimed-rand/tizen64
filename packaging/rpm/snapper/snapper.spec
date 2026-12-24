%global debug_package %{nil}

Name:           snapper
Version:        0.12.0
Release:        1%{?dist}
Summary:        Tool for Linux filesystem snapshot management (Btrfs/LVM)
License:        GPL-2.0-only
URL:            http://snapper.io/
Source0:        https://github.com/openSUSE/snapper/archive/refs/tags/v%{version}.tar.gz

BuildRequires:  autoconf
BuildRequires:  automake
BuildRequires:  dbus-1-devel
BuildRequires:  gcc-c++
BuildRequires:  gettext-tools
BuildRequires:  libacl-devel
BuildRequires:  libjson-c-devel
BuildRequires:  libtool
BuildRequires:  libxml2-devel
BuildRequires:  make
BuildRequires:  pkgconf-pkg-config
BuildRequires:  systemd-devel
BuildRequires:  zlib-devel

%description
Snapper is a tool for Linux filesystem snapshot management (primarily Btrfs).
Built for Tizen64 Phase 2 to fill the snapshot gap alongside btrfs-progs.

%prep
%setup -q
# Boost.System is header-only on newer Boost; drop -lboost_system link flag everywhere.
find . \( -name 'Makefile.am' -o -name 'configure.ac' \) -exec sed -i 's/-lboost_system//g' {} +

%build
autoreconf -fi
%configure --disable-doc --disable-zypp --disable-pam --disable-ext4 --disable-btrfs-quota
%make_build

%install
%make_install

%files
%license COPYING
%{_bindir}/snapper
%{_sbindir}/snapperd
%{_libdir}/libsnapper*
%{_sysconfdir}/snapper
%{_datadir}/snapper
%{_datadir}/dbus-1
%{_unitdir}/snapper*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 0.12.0-1
- Initial Tizen64 RPM spec for snapper.
