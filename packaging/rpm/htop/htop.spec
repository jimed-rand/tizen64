%global debug_package %{nil}

Name:           htop
Version:        3.4.0
Release:        1%{?dist}
Summary:        Interactive process viewer
License:        GPL-2.0-or-later
URL:            https://htop.dev/
Source0:        https://github.com/htop-dev/htop/releases/download/%{version}/%{name}-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  ncurses-devel
BuildRequires:  pkgconf-pkg-config

%description
htop is an interactive text-mode process viewer for Linux systems.

%prep
%setup -q

%build
%configure --enable-unicode
%make_build

%install
%make_install
rm -rf %{buildroot}%{_datadir}/applications %{buildroot}%{_datadir}/icons %{buildroot}%{_datadir}/pixmaps

%files
%license COPYING
%{_bindir}/htop
%{_mandir}/man1/htop.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 3.4.0-1
- Initial Tizen64 RPM spec for htop.
