%global debug_package %{nil}

Name:           ostree
Version:        2024.9
Release:        1%{?dist}
Summary:        Operating system and container binary deployment and upgrades
License:        LGPL-2.0-or-later
URL:            https://ostreedev.github.io/ostree/
Source0:        https://github.com/ostreedev/ostree/releases/download/v%{version}/libostree-%{version}.tar.xz

BuildRequires:  bison
BuildRequires:  e2fsprogs-devel
BuildRequires:  fuse3-devel
BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  libarchive-devel
BuildRequires:  libcurl-devel
BuildRequires:  libgpgme-devel
BuildRequires:  libopenssl-devel
BuildRequires:  libzstd-devel
BuildRequires:  make
BuildRequires:  pkgconf-pkg-config
BuildRequires:  systemd-devel
BuildRequires:  xz-devel
BuildRequires:  zlib-devel

%description
OSTree (libostree) is a tool and library for managing versioned immutable
filesystem trees and binary deployments, forming the storage layer of Flatpak.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against libostree.

%prep
%setup -q -n libostree-%{version}

%build
%configure \
    --disable-static \
    --disable-gtk-doc \
    --disable-man \
    --enable-introspection=no \
    --with-curl \
    --with-openssl \
    --with-libarchive \
    --without-selinux \
    --without-avahi \
    --without-soup3 \
    --with-systemdsystemunitdir=%{_unitdir}
%make_build

%install
%make_install
rm -f %{buildroot}%{_libdir}/*.la

%files
%license COPYING
%{_bindir}/ostree
%{_bindir}/rofiles-fuse
%{_libdir}/libostree-1.so.*
%{_prefix}/lib/ostree
%{_unitdir}/ostree-*
/usr/lib/systemd/system-generators/ostree-system-generator
/usr/lib/tmpfiles.d/ostree-tmpfiles.conf
%{_libexecdir}/libostree
%{_sysconfdir}/grub.d/15_ostree
%{_sysconfdir}/ostree*
%{_datadir}/ostree
%{_datadir}/bash-completion

%files devel
%{_includedir}/ostree-1
%{_libdir}/libostree-1.so
%{_libdir}/pkgconfig/ostree-1.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2024.9-1
- Initial Flatpak dependency RPM spec for OSTree (libostree).
