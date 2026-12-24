%global debug_package %{nil}

Name:           pciutils
Version:        3.13.0
Release:        1%{?dist}
Summary:        PCI bus configuration space access tools (lspci, setpci)
License:        GPL-2.0-or-later
URL:            https://mj.ucw.cz/sw/pciutils/
Source0:        https://cdn.kernel.org/pub/software/utils/pciutils/%{name}-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  zlib-devel

%description
The pciutils package contains utilities for inspecting and configuring PCI
devices (lspci, setpci, update-pciids).

%prep
%setup -q

%build
make PREFIX=/usr SBINDIR=/usr/sbin SHARED=no ZLIB=yes -j"$(nproc)"

%install
rm -rf %{buildroot}
make install install-lib PREFIX=/usr SBINDIR=/usr/sbin DESTDIR=%{buildroot} SHARED=no ZLIB=yes

%files
%license COPYING
%{_bindir}/lspci
%{_sbindir}/pcilmr
%{_sbindir}/setpci
%{_sbindir}/update-pciids
%{_datadir}/pci.ids*
%{_mandir}/man*/*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 3.13.0-1
- Initial Tizen64 RPM spec for pciutils.
