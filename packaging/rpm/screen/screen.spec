%global debug_package %{nil}

Name:           screen
Version:        5.0.0
Release:        1%{?dist}
Summary:        Full-screen window manager / terminal multiplexer
License:        GPL-3.0-or-later
URL:            https://www.gnu.org/software/screen/
Source0:        https://ftpmirror.gnu.org/gnu/screen/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  ncurses-devel
BuildRequires:  pkgconf-pkg-config

%description
GNU Screen is a full-screen window manager that multiplexes a physical terminal
between several processes. Packaged in Tizen64 to close the CLI tool gap
alongside tmux.

%prep
%setup -q

%build
%configure --enable-pam=no
%make_build

%install
rm -rf %{buildroot}
%make_install
rm -rf %{buildroot}%{_infodir}

%files
%license COPYING
%{_bindir}/screen
%{_datadir}/screen
%{_mandir}/man1/screen.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 5.0.0-1
- Initial Tizen64 gap-closure RPM spec for GNU screen.
