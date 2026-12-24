%global debug_package %{nil}

Name:           dracut
Version:        105
Release:        1%{?dist}
Summary:        Initramfs generator using udev
License:        GPL-2.0-or-later AND LGPL-2.1-or-later
URL:            https://github.com/dracut-ng/dracut-ng
Source0:        https://github.com/dracut-ng/dracut-ng/archive/refs/tags/%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  libkmod-devel
BuildRequires:  make
BuildRequires:  pkgconf-pkg-config

%description
dracut creates an initial image used by the kernel for preloading the block
device modules (such as IDE, SCSI, NVMe, or RAID) needed to access the root
filesystem. Packaged in Tizen64 to close the initramfs generator gap.

%prep
%setup -q -n dracut-ng-%{version}

%build
./configure --prefix=/usr --sysconfdir=/etc --libdir=%{_libdir} --disable-documentation --systemdsystemunitdir=%{_unitdir}
%make_build

%install
rm -rf %{buildroot}
%make_install

%files
%license COPYING
%{_bindir}/dracut
%{_bindir}/lsinitrd
%{_prefix}/lib/dracut
%{_sysconfdir}/dracut.conf
%{_sysconfdir}/dracut.conf.d
%{_unitdir}/*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 105-1
- Initial Tizen64 gap-closure RPM spec for dracut.
