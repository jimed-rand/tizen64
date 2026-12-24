%global debug_package %{nil}

Name:           git
Version:        2.48.1
Release:        1%{?dist}
Summary:        Fast, scalable, distributed revision control system
License:        GPL-2.0-only
URL:            https://git-scm.com/
Source0:        https://www.kernel.org/pub/software/scm/git/%{name}-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  libcurl-devel
BuildRequires:  libopenssl-devel
BuildRequires:  zlib-devel
BuildRequires:  gettext-tools

%description
Git is a distributed version control system designed to handle everything from
small to very large projects with speed and efficiency.

%prep
%setup -q

%build
make prefix=/usr NO_TCLTK=1 NO_GETTEXT=1 NO_EXPAT=1 -j"$(nproc)" all

%install
rm -rf %{buildroot}
make prefix=/usr NO_TCLTK=1 NO_GETTEXT=1 NO_EXPAT=1 DESTDIR=%{buildroot} install

%files
%license COPYING
%{_bindir}/git*
%{_libexecdir}/git-core
%{_datadir}/git-core

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.48.1-1
- Initial Tizen64 RPM spec for git.
