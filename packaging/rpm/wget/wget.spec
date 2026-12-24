%global debug_package %{nil}

Name:           wget
Version:        1.25.0
Release:        1%{?dist}
Summary:        Utility for retrieving files using HTTP, HTTPS, and FTP
License:        GPL-3.0-or-later
URL:            https://www.gnu.org/software/wget/
Source0:        https://ftpmirror.gnu.org/gnu/wget/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  libopenssl-devel
BuildRequires:  pkgconf-pkg-config

%description
GNU Wget is a free software package for retrieving files using HTTP, HTTPS, FTP,
and FTPS.

%prep
%setup -q

%build
%configure --with-ssl=openssl --disable-nls
%make_build

%install
%make_install
rm -rf %{buildroot}%{_infodir}

%files
%license COPYING
%{_bindir}/wget
%{_sysconfdir}/wgetrc
%{_mandir}/man1/wget.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.25.0-1
- Initial Tizen64 RPM spec for wget.
