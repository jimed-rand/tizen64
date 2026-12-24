%global debug_package %{nil}

Name:           ncdu
Version:        1.21
Release:        1%{?dist}
Summary:        NCurses Disk Usage analyzer
License:        MIT
URL:            https://dev.yorhel.nl/ncdu
Source0:        https://dev.yorhel.nl/download/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  ncurses-devel
BuildRequires:  pkgconf-pkg-config

%description
ncdu is a disk usage analyzer with an ncurses interface (C LTS 1.x branch).

%prep
%setup -q

%build
%configure
%make_build

%install
%make_install

%files
%license COPYING
%{_bindir}/ncdu
%{_mandir}/man1/ncdu.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.21-1
- Initial Tizen64 RPM spec for ncdu.
