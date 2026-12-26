%global debug_package %{nil}
%bcond_with build_libzyppng
%bcond_with zchunk
%bcond_without zstd
%bcond_without bz2
%bcond_without xz
%bcond_without classic_rpmtrans_as_default
%bcond_without keep_legacy_zyppconf

%if 0%{?suse_version} >= 1600
%define libsolv_devel_package libsolv-devel-static
%else
%define libsolv_devel_package libsolv-devel
%endif

%define zyppconfdir %{_sysconfdir}
%define min_curl_version 7.19.4

Name:           libzypp
Version:        17.38.19
Release:        1%{?dist}
Summary:        Library for package, patch, pattern and product management
License:        GPL-2.0-or-later
URL:            https://github.com/openSUSE/libzypp
Source0:        https://github.com/openSUSE/libzypp/archive/refs/tags/%{version}/%{name}-%{version}.tar.gz

Conflicts:      python2-zypp-plugin < 0.6.4
Conflicts:      python3-zypp-plugin < 0.6.4
Conflicts:      zypper < 1.14.91

Provides:       libzypp(plugin) = 0.1
Provides:       libzypp(plugin:appdata) = 0
Provides:       libzypp(plugin:commit) = 1
Provides:       libzypp(plugin:services) = 1
Provides:       libzypp(plugin:system) = 1
Provides:       libzypp(plugin:urlresolver) = 0
Provides:       libzypp(plugin:repoverification) = 0
Provides:       libzypp(plugin:sigcheck) = 0
Provides:       libzypp(repovarexpand) = 1.1
Provides:       libzypp(econf) = 0

BuildRequires:  cmake >= 3.17
BuildRequires:  gcc-c++ >= 7
BuildRequires:  gettext-tools
BuildRequires:  glib2-devel
%if 0%{?suse_version} >= 1330
BuildRequires:  libboost_headers-devel
BuildRequires:  libboost_program_options-devel
BuildRequires:  libboost_test-devel
BuildRequires:  libboost_thread-devel
%else
BuildRequires:  boost-devel
%endif
%if %{with bz2}
%if 0%{?suse_version}
BuildRequires:  libbz2-devel
%else
BuildRequires:  bzip2-devel
%endif
%endif
BuildRequires:  libcurl-devel >= %{min_curl_version}
BuildRequires:  libgpgme-devel
BuildRequires:  libsigc++2-devel
BuildRequires:  %{libsolv_devel_package}
BuildRequires:  libxml2-devel
%if %{with zchunk}
BuildRequires:  libzck-devel
%endif
%if %{with zstd}
BuildRequires:  libzstd-devel
%endif
BuildRequires:  pkgconf-pkg-config
BuildRequires:  pkgconfig(libudev)
BuildRequires:  pkgconfig(openssl)
BuildRequires:  readline-devel >= 5.1
BuildRequires:  rpm
BuildRequires:  rpm-devel > 4.4
BuildRequires:  rubygem(asciidoctor)
%if %{with xz}
BuildRequires:  xz-devel
%endif
BuildRequires:  yaml-cpp-devel
BuildRequires:  zlib-devel

Requires:       libcurl >= %{min_curl_version}
Requires:       libsolv-tools
Requires:       rpm

%description
libzypp is the package management library that powers zypper. Packaged for
Tizen64 (Tizen 10 and Tizen Rolling) with /etc/zypp/zypp.conf,
CLASSIC_RPMTRANS default backend, and zchunk/libproxy disabled to avoid
non-Tizen dependencies.

%package devel
Summary:        Header files for libzypp, a library for package management
Provides:       libzypp-tui-devel = 1
Requires:       %{name} = %{version}-%{release}
%if 0%{?suse_version} >= 1330
Requires:       libboost_headers-devel
Requires:       libboost_program_options-devel
Requires:       libboost_test-devel
Requires:       libboost_thread-devel
%else
Requires:       boost-devel
%endif
Requires:       bzip2
Requires:       glibc-devel
Requires:       libcurl-devel >= %{min_curl_version}
Requires:       %{libsolv_devel_package}
Requires:       libstdc++-devel
Requires:       libudev-devel
Requires:       libxml2-devel
Requires:       pkgconfig(openssl)
Requires:       popt-devel
Requires:       rpm-devel > 4.4
Requires:       zlib-devel

%description devel
Development files for libzypp, a library for package, patch, pattern
and product management.

%prep
%setup -q -n %{name}-%{version}

%build
mkdir -p build
cd build

export CFLAGS="%{optflags}"
export CXXFLAGS="%{optflags}"

CMAKE_FLAGS=""
%if 0%{?suse_version}
CMAKE_FLAGS="-DSUSE=1"
%endif

cmake .. $CMAKE_FLAGS \
    -DCMAKE_INSTALL_PREFIX=%{_prefix} \
    -DDOC_INSTALL_DIR=%{_docdir} \
    -DDISABLE_AUTODOCS=1 \
    -DDISABLE_LIBPROXY=ON \
    -DENABLE_BUILD_TESTS=OFF \
    -DDISABLE_MEDIABACKEND_TESTS=1 \
    -DLIB=%{_lib} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SKIP_RPATH=1 \
    -DCMAKE_INSTALL_LIBEXECDIR=%{_libexecdir} \
    -DZYPPCONFDIR=%{zyppconfdir} \
    -DBUILD_LIBZYPPNG=%{?with_build_libzyppng:1}%{?!with_build_libzyppng:0} \
    -DKEEP_LEGACY_ZYPPCONF=%{?with_keep_legacy_zyppconf:1}%{?!with_keep_legacy_zyppconf:0} \
    -DENABLE_ZCHUNK_COMPRESSION=%{?with_zchunk:1}%{?!with_zchunk:0} \
    -DENABLE_ZSTD_COMPRESSION=%{?with_zstd:1}%{?!with_zstd:0} \
    -DLIBZYPP_CONFIG_USE_CLASSIC_RPMTRANS_BY_DEFAULT=%{?with_classic_rpmtrans_as_default:1}%{?!with_classic_rpmtrans_as_default:0}

%make_build VERBOSE=1

%install
cd build
%make_install

mkdir -p %{buildroot}%{_sysconfdir}/zypp/repos.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/services.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/systemCheck.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/vars.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/vendors.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/multiversion.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/needreboot.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/credentials.d
mkdir -p %{buildroot}%{_sysconfdir}/zypp/zypp.conf.d
mkdir -p %{buildroot}%{_prefix}/lib/zypp/plugins/{appdata,commit,services,sigcheck,system,urlresolver}
mkdir -p %{buildroot}%{_var}/lib/zypp
mkdir -p %{buildroot}%{_var}/log/zypp
mkdir -p %{buildroot}%{_var}/cache/zypp

cd ..
%{find_lang} zypp

%post -p /sbin/ldconfig
%postun -p /sbin/ldconfig

%files -f zypp.lang
%license COPYING
%dir %{_sysconfdir}/zypp
%dir %{_sysconfdir}/zypp/repos.d
%dir %{_sysconfdir}/zypp/services.d
%dir %{_sysconfdir}/zypp/systemCheck.d
%dir %{_sysconfdir}/zypp/vars.d
%dir %{_sysconfdir}/zypp/vendors.d
%dir %{_sysconfdir}/zypp/multiversion.d
%dir %{_sysconfdir}/zypp/needreboot.d
%dir %{_sysconfdir}/zypp/credentials.d
%dir %{_sysconfdir}/zypp/zypp.conf.d
%config(noreplace) %{_sysconfdir}/zypp/needreboot
%config(noreplace) %{_sysconfdir}/zypp/systemCheck
%config(noreplace) %{_sysconfdir}/zypp/zypp.conf
%config(noreplace) %{_sysconfdir}/logrotate.d/zypp-history.lr
%dir %{_var}/lib/zypp
%if "%{_libexecdir}" != "%{_prefix}/lib"
%dir %{_libexecdir}/zypp
%endif
%dir %attr(750,root,root) %{_var}/log/zypp
%dir %{_var}/cache/zypp
%{_prefix}/lib/zypp
%{_datadir}/zypp
%{_bindir}/*
%{_libexecdir}/zypp/zypp-rpm
%{_libdir}/libzypp*so.*
%doc %{_mandir}/man1/*.1.*
%doc %{_mandir}/man5/*.5.*

%files devel
%{_libdir}/cmake/Zypp
%{_libdir}/libzypp.so
%{_libdir}/libzypp-tui.a
%{_includedir}/zypp
%{_includedir}/zypp-core
%{_includedir}/zypp-media
%{_includedir}/zypp-curl
%{_includedir}/zypp-tui
%{_includedir}/zypp-common
%{_libdir}/pkgconfig/libzypp.pc

%changelog
* Fri Dec 25 2026 Tizen64 Community <tizen64@example.invalid> - 17.38.19-1
- Adapt libzypp 17.38.19 spec for Tizen 10 and Tizen Rolling compatibility.
- Use Tizen package names (libcurl, libsolv-tools) without build-host version pinning.
- Disable zchunk and libproxy, keep /etc/zypp/zypp.conf and /etc/logrotate.d.
- Switch Source0 to direct upstream GitHub release archive URL.
