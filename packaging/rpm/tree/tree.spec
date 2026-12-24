%global debug_package %{nil}

Name:           tree
Version:        2.2.1
Release:        1%{?dist}
Summary:        File system tree viewer
License:        GPL-2.0-or-later
URL:            https://gitlab.com/OldManProgrammer/unix-tree
Source0:        https://gitlab.com/OldManProgrammer/unix-tree/-/archive/%{version}/unix-tree-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make

%description
tree is a recursive directory listing command that produces a depth indented
listing of files.

%prep
%setup -q -n unix-tree-%{version}

%build
make -j"$(nproc)"

%install
rm -rf %{buildroot}
make install PREFIX=%{buildroot}/usr MANDIR=%{buildroot}%{_mandir}

%files
%license LICENSE
%{_bindir}/tree
%{_mandir}/man1/tree.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.2.1-1
- Initial Tizen64 RPM spec for tree.
