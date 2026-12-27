%global debug_package %{nil}

Name:           xfsprogs
Version:        6.12.0
Release:        1%{?dist}
Summary:        Utilities for managing the XFS filesystem
License:        GPL-2.0-or-later AND LGPL-2.1-or-later
URL:            https://xfs.org/
Source0:        https://www.kernel.org/pub/linux/utils/fs/xfs/xfsprogs/%{name}-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  libblkid-devel
BuildRequires:  libinih-devel
BuildRequires:  liburcu-devel
BuildRequires:  libuuid-devel
BuildRequires:  pkgconf-pkg-config

%description
A set of commands to use the XFS filesystem, including mkfs.xfs, xfs_repair,
xfs_info, and xfs_admin.

%prep
%setup -q

%build
%configure --enable-gettext=no --enable-editline=no --enable-libicu=no
%make_build

%install
rm -rf %{buildroot}
make DESTDIR=%{buildroot} install

%files
%license LICENSES/*
%{_sbindir}/*
%{_libdir}/libhandle*
%{_datadir}/xfsprogs
%{_mandir}/man*/*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 6.12.0-1
- Initial Tizen64 RPM spec for xfsprogs.
