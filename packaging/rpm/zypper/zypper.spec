%global debug_package %{nil}
%bcond_with tests

Name:           zypper
Version:        1.14.103
Release:        1%{?dist}
Summary:        Command line software manager using libzypp
License:        GPL-2.0-or-later
URL:            https://github.com/openSUSE/zypper
Source0:        https://github.com/openSUSE/zypper/archive/refs/tags/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  augeas-devel >= 1.10.0
%if 0%{?suse_version} > 1325
BuildRequires:  libboost_headers-devel
%else
BuildRequires:  boost-devel >= 1.33.1
%endif
BuildRequires:  cmake >= 3.10
BuildRequires:  gcc-c++ >= 7
BuildRequires:  gettext-tools >= 0.15
BuildRequires:  libxml2-devel
BuildRequires:  libzypp-devel >= 17.38.0
BuildRequires:  libzypp-tui-devel >= 1
BuildRequires:  readline-devel >= 5.1
BuildRequires:  rubygem(asciidoctor)

Provides:       y2pmsh
Obsoletes:      y2pmsh < %{version}
Provides:       zypper(auto-agree-with-product-licenses)
Provides:       zypper(oldpackage)
Provides:       zypper(updatestack-only)
Provides:       zypper(purge-kernels)
Provides:       zypper(include-all-archs)
Provides:       zypper-tizen-config = %{version}-%{release}
Obsoletes:      zypper-tizen-config < %{version}-%{release}

Requires:       augeas-libs >= 1.10.0
Requires:       libzypp >= 17.38.0

%description
Zypper is a command line tool for managing software using libzypp. It can be
used to add package repositories, search for packages, install, remove, or
update packages, verify dependencies, and more. Adapted for Tizen64 (Tizen 10
and Tizen Rolling) with native /etc paths and Tizen package names.

%package log
Summary:        CLI for accessing the zypper logfile
Requires:       gawk
Requires:       grep
Requires:       /bin/bash
BuildArch:      noarch

%description log
CLI for accessing the zypper logfile.

%package aptitude
Summary:        aptitude compatibility with zypper
Requires:       perl
Requires:       zypper = %{version}-%{release}
BuildArch:      noarch

%description aptitude
Provides compatibility to Debian's aptitude command using zypper.

%package needs-restarting
Summary:        needs-restarting compatibility with zypper
Requires:       zypper = %{version}-%{release}
BuildArch:      noarch

%description needs-restarting
Provides compatibility to YUM needs-restarting command using zypper.

%prep
%setup -q -n %{name}-%{version}

%build
mkdir -p build
cd build

export CFLAGS="%{optflags}"
export CXXFLAGS="%{optflags}"
export LDFLAGS="-Wl,--as-needed -fpie %{optflags}"

cmake \
    -DCMAKE_INSTALL_PREFIX=%{_prefix} \
    -DSYSCONFDIR=%{_sysconfdir} \
    -DMANDIR=%{_mandir} \
    -DCMAKE_VERBOSE_MAKEFILE=TRUE \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DENABLE_BUILD_TESTS=%{?with_tests:ON}%{?!with_tests:OFF} \
    ..

%make_build

%if %{with tests}
%check
cd build/tests
ctest --output-on-failure .
%endif

%install
cd build
%make_install

mkdir -p %{buildroot}%{_prefix}/lib/zypper/commands
ln -s zypper %{buildroot}%{_bindir}/yzpper

cd ..
%find_lang zypper
install -d -m755 %{buildroot}%{_var}/log
touch %{buildroot}%{_var}/log/zypper.log

%files -f zypper.lang
%license COPYING
%config(noreplace) %{_sysconfdir}/zypp/zypper.conf
%config(noreplace) %{_sysconfdir}/logrotate.d/zypper.lr
%config(noreplace) %{_sysconfdir}/logrotate.d/zypp-refresh.lr
%{_datadir}/bash-completion/completions/zypper
%{_bindir}/zypper
%{_bindir}/yzpper
%{_bindir}/installation_sources
%{_sbindir}/zypp-refresh
%dir %{_datadir}/zypper
%{_datadir}/zypper/zypper.aug
%dir %{_datadir}/zypper/xml
%{_datadir}/zypper/xml/xmlout.rnc
%{_prefix}/lib/zypper
%{_mandir}/man8/zypper.8%{?ext_man}
%{_mandir}/man8/zypp-refresh.8%{?ext_man}
%doc %dir %{_docdir}/zypper
%doc %{_docdir}/zypper/HACKING
%ghost %config(noreplace) %attr(640,root,root) %{_var}/log/zypper.log

%files log
%{_sbindir}/zypper-log
%{_mandir}/man8/zypper-log.8%{?ext_man}

%files aptitude
%{_bindir}/aptitude
%{_bindir}/apt-get
%{_bindir}/apt
%dir %{_sysconfdir}/zypp/apt-packagemap.d/
%config(noreplace) %{_sysconfdir}/zypp/apt-packagemap.d/*

%files needs-restarting
%{_bindir}/needs-restarting
%{_mandir}/man1/needs-restarting.1%{?ext_man}

%changelog
* Fri Dec 25 2026 Tizen64 Community <tizen64@example.invalid> - 1.14.103-1
- Adapt zypper 1.14.103 spec for Tizen 10 and Tizen Rolling compatibility.
- Replace libaugeas0 with augeas-libs, drop SUSE _distconfdir migration blocks.
- Gate ctest behind %%bcond_with tests (default off for rpmbuild).
- Switch Source0 to direct upstream GitHub release archive URL.
