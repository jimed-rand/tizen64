%global debug_package %{nil}

Name:           open-vm-tools
Version:        12.5.0
Release:        1%{?dist}
Summary:        Open Virtual Machine Tools for VMware guests
License:        GPL-2.0-only AND LGPL-2.1-only
URL:            https://github.com/vmware/open-vm-tools
Source0:        https://github.com/vmware/open-vm-tools/archive/refs/tags/stable-%{version}.tar.gz

BuildRequires:  autoconf
BuildRequires:  automake
BuildRequires:  gcc
BuildRequires:  gcc-c++
BuildRequires:  glib2-devel
BuildRequires:  libcurl-devel
BuildRequires:  libopenssl-devel
BuildRequires:  libtirpc-devel
BuildRequires:  rpcgen
BuildRequires:  libmspack-devel
BuildRequires:  libtool
BuildRequires:  libxml2-devel
BuildRequires:  make
BuildRequires:  pkgconf-pkg-config

%description
open-vm-tools is the open-source implementation of VMware Tools for Linux
guests, providing vmtoolsd, time synchronization, power actions, and guest info.

%package desktop
Summary:        Desktop/Wayland integration plugins for open-vm-tools
Requires:       %{name} = %{version}-%{release}

%description desktop
Optional desktop integration metadata/config for VMware guests when a Wayland
compositor is installed. Not installed by default on CLI-only Tizen64 images.

%prep
%setup -q -n open-vm-tools-stable-%{version}
sed -i 's/^void g_free(void \*p)/void (g_free)(void *p)/' open-vm-tools/lib/rpcChannel/glib_stubs.c

%build
pushd open-vm-tools
autoreconf -fi
export CFLAGS="%{optflags} -std=gnu17 -Wno-error=discarded-qualifiers"
%configure \
    --without-x \
    --without-gtk3 \
    --without-gtkmm3 \
    --without-pam \
    --without-dnet \
    --without-icu \
    --without-kernel-modules \
    --without-xmlsecurity \
    --disable-docs \
    --disable-tests
%make_build
popd

%install
rm -rf %{buildroot}
make -C open-vm-tools DESTDIR=%{buildroot} install
rm -f %{buildroot}%{_libdir}/*.la
mkdir -p %{buildroot}%{_unitdir}
cat > %{buildroot}%{_unitdir}/vmtoolsd.service <<'UNIT'
[Unit]
Description=Service for virtual machines hosted on VMware
ConditionVirtualization=vmware
DefaultDependencies=no
Before=basic.target
After=local-fs.target

[Service]
ExecStart=/usr/bin/vmtoolsd
Restart=on-failure

[Install]
WantedBy=multi-user.target
UNIT
mkdir -p %{buildroot}%{_datadir}/open-vm-tools-desktop
echo "Install Wayland compositor before enabling VMware desktop drag/drop/clipboard." \
    > %{buildroot}%{_datadir}/open-vm-tools-desktop/README

%files
%license open-vm-tools/COPYING
%{_bindir}/*
%{_libdir}/*
%{_sysconfdir}/vmware-tools
%{_sysconfdir}/pam.d/vmtoolsd
/lib/udev/rules.d/99-vmware-scsi-udev.rules
%{_includedir}/libDeployPkg
%{_includedir}/vmGuestLib
%{_datadir}/open-vm-tools
%{_unitdir}/vmtoolsd.service

%files desktop
%{_datadir}/open-vm-tools-desktop

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 12.5.0-1
- Initial Tizen64 RPM spec for open-vm-tools (with optional desktop subpackage).
