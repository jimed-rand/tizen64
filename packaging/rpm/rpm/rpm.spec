%global debug_package %{nil}
%global librpmsover 10

Name:           rpm
Version:        4.20.1
Release:        1%{?dist}
Summary:        The RPM Package Manager
License:        GPL-2.0-or-later
URL:            https://rpm.org/
Source0:        https://ftp.osuosl.org/pub/rpm/releases/rpm-4.20.x/rpm-%{version}.tar.bz2
Source1:        https://github.com/rpm-software-management/libpgpr/archive/refs/tags/1.3/libpgpr-1.3.tar.gz

BuildRequires:  binutils
BuildRequires:  bzip2
BuildRequires:  cmake >= 3.18
BuildRequires:  file-devel
BuildRequires:  findutils
BuildRequires:  gcc
BuildRequires:  gettext-tools
BuildRequires:  glibc-devel
BuildRequires:  gzip
BuildRequires:  libacl-devel
BuildRequires:  libarchive-devel
BuildRequires:  libbz2-devel
BuildRequires:  libcap-devel
BuildRequires:  libdw-devel
BuildRequires:  libelf-devel
BuildRequires:  libgcrypt-devel
BuildRequires:  lua-devel >= 5.2
BuildRequires:  make
BuildRequires:  ncurses-devel
BuildRequires:  patch
BuildRequires:  pkgconf-pkg-config
BuildRequires:  popt-devel
BuildRequires:  xz-devel
BuildRequires:  pkgconfig(libzstd)
BuildRequires:  pkgconfig(zlib)

Provides:       rpm-libs = %{version}-%{release}
Provides:       rpm_flushes_runposttrans
Provides:       rpminst

%description
RPM Package Manager is the main tool for installing, querying, verifying, and
managing software packages on Tizen64. Built with read-only Berkeley DB
(bdb_ro) and native NDB support so existing Tizen 10 and Tizen Rolling
/var/lib/rpm databases open seamlessly and migrate cleanly via
'rpmdb --rebuilddb'.

%package -n librpmbuild%{librpmsover}
Summary:        Library for building RPM packages
Conflicts:      rpm < %{version}

%description -n librpmbuild%{librpmsover}
This package contains the shared library with functions for building RPM
packages.

%package devel
Summary:        Development files for librpm
Requires:       rpm = %{version}-%{release}
Requires:       popt-devel

%description devel
Headers, pkg-config files, and CMake metadata for developing software against
librpm.

%package build
Summary:        Tools and scripts to create RPM packages
Requires:       librpmbuild%{librpmsover} = %{version}-%{release}
Requires:       rpm = %{version}-%{release}
Provides:       rpm:%{_bindir}/rpmbuild
Provides:       rpmbuild
Requires:       binutils
Requires:       bzip2
Requires:       coreutils
Requires:       cpio
Requires:       diffutils
Requires:       file
Requires:       findutils
Requires:       gawk
Requires:       gcc
Requires:       grep
Requires:       gzip
Requires:       make
Requires:       patch
Requires:       sed
Requires:       tar
Requires:       util-linux
Requires:       which
Requires:       xz
Conflicts:      rpm < 4.15.0

%description build
Tools and helper scripts required to build RPM packages with rpmbuild.

%package plugin-unshare
Summary:        RPM plugin for Linux namespace isolation functionality
Requires:       rpm = %{version}-%{release}

%description plugin-unshare
RPM transaction plugin providing Linux namespace isolation support.

%package plugin-prioreset
Summary:        RPM plugin for resetting scriptlet priorities
Requires:       rpm = %{version}-%{release}

%description plugin-prioreset
RPM transaction plugin for resetting scriptlet priorities.

%package plugin-syslog
Summary:        RPM plugin for syslog logging functionality
Requires:       rpm = %{version}-%{release}

%description plugin-syslog
RPM transaction plugin for logging package transactions to syslog.

%prep
%setup -q -n rpm-%{version}
pushd rpmio
tar xf %{SOURCE1}
ln -s libpgpr-* rpmpgp_legacy
popd

%build
export CFLAGS="%{optflags} -ffunction-sections"
export LDFLAGS="-Wl,-Bsymbolic-functions -ffunction-sections"

mkdir -p _build
cd _build
cmake .. \
    -DCMAKE_INSTALL_PREFIX:PATH=%{_prefix} \
    -DCMAKE_INSTALL_MANDIR:PATH=share/man \
    -DCMAKE_INSTALL_INFODIR:PATH=share/info \
    -DCMAKE_INSTALL_DOCDIR:PATH=%{_defaultdocdir}/%{name} \
    -DCMAKE_INSTALL_LIBDIR:PATH=%{_libdir} \
    -DCMAKE_INSTALL_FULL_SYSCONFDIR:PATH=/etc \
    -DCMAKE_INSTALL_FULL_LOCALSTATEDIR:PATH=/var \
    -DCMAKE_INSTALL_SHAREDSTATEDIR:PATH=/var/lib \
    -DCMAKE_INSTALL_FULL_SHAREDSTATEDIR:PATH=/var/lib \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DRPM_VENDOR=tizen \
    -DENABLE_OPENMP=ON \
    -DENABLE_NDB=ON \
    -DENABLE_BDB_RO=ON \
    -DENABLE_SQLITE=OFF \
    -DENABLE_PYTHON=OFF \
    -DENABLE_TESTSUITE=OFF \
    -DWITH_ARCHIVE=ON \
    -DWITH_READLINE=OFF \
    -DWITH_SELINUX=OFF \
    -DWITH_AUDIT=OFF \
    -DWITH_DBUS=OFF \
    -DWITH_FAPOLICYD=OFF \
    -DWITH_IMAEVM=OFF \
    -DWITH_SEQUOIA=OFF \
    -DWITH_LEGACY_OPENPGP=ON \
    -D__AR:FILEPATH=ar \
    -D__AS:FILEPATH=as \
    -D__CC:FILEPATH=gcc \
    -D__CPP:FILEPATH="gcc -E" \
    -D__CXX:FILEPATH=g++ \
    -D__GPG:FILEPATH=/usr/bin/gpg2 \
    -D__AWK:FILEPATH=/usr/bin/gawk
%make_build

%install
pushd _build
%make_install
popd

mkdir -p %{buildroot}/etc/rpm
mkdir -p %{buildroot}/var/lib/rpm
mkdir -p %{buildroot}%{_prefix}/lib/rpm/macros.d

# Clean non-Tizen/legacy helper scripts if installed.
rm -f %{buildroot}%{_prefix}/lib/rpm/rpm2cpio.sh \
      %{buildroot}%{_prefix}/lib/rpm/brp-redhat \
      %{buildroot}%{_prefix}/lib/rpm/sysusers.sh \
      %{buildroot}%{_prefix}/lib/rpm/fileattrs/sysusers.attr \
      %{buildroot}%{_mandir}/man8/rpm-plugin-selinux* \
      %{buildroot}%{_mandir}/man8/rpm-plugin-ima* \
      %{buildroot}%{_mandir}/man8/rpm-plugin-fapolicyd*

%post -p /sbin/ldconfig
%postun -p /sbin/ldconfig

%files
%license COPYING
%dir /etc/rpm
%dir /var/lib/rpm
%{_bindir}/gendiff
%{_bindir}/rpm
%{_bindir}/rpm2archive
%{_bindir}/rpm2cpio
%{_bindir}/rpmdb
%{_bindir}/rpmgraph
%{_bindir}/rpmkeys
%{_bindir}/rpmlua
%{_bindir}/rpmquery
%{_bindir}/rpmsign
%{_bindir}/rpmverify
%{_bindir}/rpmsort
%dir %{_prefix}/lib/rpm
%{_prefix}/lib/rpm/macros
%{_prefix}/lib/rpm/macros.d/
%{_prefix}/lib/rpm/platform/
%{_prefix}/lib/rpm/rpm.supp
%{_prefix}/lib/rpm/rpmdb_*
%{_prefix}/lib/rpm/rpmpopt-*
%{_prefix}/lib/rpm/rpmrc
%{_prefix}/lib/rpm/rpmdump
%{_prefix}/lib/rpm/tgpg
%exclude %{_prefix}/lib/rpm/macros.d/macros.transaction_*
%exclude %{_mandir}/man8/rpm-plugin-*
%{_libdir}/rpm-plugins/
%{_libdir}/librpm.so.*
%{_libdir}/librpmio.so.*
%{_libdir}/librpmsign.so.*
%doc %{_mandir}/man[18]/*.[18]*

%files -n librpmbuild%{librpmsover}
%{_libdir}/librpmbuild.so.%{librpmsover}
%{_libdir}/librpmbuild.so.%{librpmsover}.*

%files build
%{_bindir}/rpmbuild
%{_bindir}/rpmspec
%{_prefix}/lib/rpm/brp-*
%{_prefix}/lib/rpm/check-*
%{_prefix}/lib/rpm/elfdeps
%{_prefix}/lib/rpm/rpmdeps
%{_prefix}/lib/rpm/rpmuncompress
%{_prefix}/lib/rpm/*find*
%{_prefix}/lib/rpm/fileattrs/
%{_prefix}/lib/rpm/*.prov
%{_prefix}/lib/rpm/*.req
%{_prefix}/lib/rpm/pkgconfigdeps.sh
%{_prefix}/lib/rpm/rpm_macros_provides.sh

%files devel
%{_includedir}/rpm/
%{_libdir}/librpm.so
%{_libdir}/librpmbuild.so
%{_libdir}/librpmio.so
%{_libdir}/librpmsign.so
%{_libdir}/pkgconfig/rpm.pc
%{_libdir}/cmake/rpm/

%files plugin-unshare
%{_prefix}/lib/rpm/macros.d/macros.transaction_unshare
%doc %{_mandir}/man8/rpm-plugin-unshare*

%files plugin-prioreset
%{_prefix}/lib/rpm/macros.d/macros.transaction_prioreset
%doc %{_mandir}/man8/rpm-plugin-prioreset*

%files plugin-syslog
%{_prefix}/lib/rpm/macros.d/macros.transaction_syslog
%doc %{_mandir}/man8/rpm-plugin-syslog*

%changelog
* Fri Dec 25 2026 Tizen64 Community <tizen64@example.invalid> - 4.20.1-1
- Adapt rpm 4.20.1 spec for Tizen 10 and Tizen Rolling compatibility.
- Keep /var/lib/rpm dbpath with NDB + read-only Berkeley DB (bdb_ro).
- Drop SUSE-only dependencies (rpm-config-SUSE, fillup, SELinux, IMA, fapolicyd).
- Switch Source0/Source1 to direct upstream HTTPS URLs.
