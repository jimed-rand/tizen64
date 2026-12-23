Name:           nano
Version:        8.3
Release:        1%{?dist}
Summary:        Small, friendly text editor (GNU nano)
License:        GPL-3.0-or-later
URL:            https://www.nano-editor.org/
Source0:        https://www.nano-editor.org/dist/v8/%{name}-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  ncurses-devel
BuildRequires:  pkgconf-pkg-config

%description
GNU nano is a small and friendly terminal text editor. Packaged manually in
Tizen64 Phase 2 to fill the CLI editor gap without pulling RPMs from external
distribution repositories (vim is intentionally excluded).

%prep
%setup -q

%build
%configure \
    --enable-utf8 \
    --enable-color \
    --enable-nanorc \
    --disable-nls
%make_build

%install
%make_install
rm -rf %{buildroot}%{_infodir} %{buildroot}%{_datadir}/doc

%files
%license COPYING
%{_bindir}/nano
%{_bindir}/rnano
%{_datadir}/nano
%{_mandir}/man1/nano.1*
%{_mandir}/man1/rnano.1*
%{_mandir}/man5/nanorc.5*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 8.3-1
- Initial Phase 2 manual RPM spec for GNU nano.
