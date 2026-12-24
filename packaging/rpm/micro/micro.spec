%global debug_package %{nil}

Name:           micro
Version:        2.0.14
Release:        1%{?dist}
Summary:        Modern and intuitive terminal-based text editor
License:        MIT
URL:            https://micro-editor.github.io/
Source0:        https://github.com/zyedidia/micro/archive/refs/tags/v%{version}.tar.gz

BuildRequires:  go
BuildRequires:  make

%description
micro is a modern terminal-based text editor that aims to be easy to use and
intuitive while taking advantage of the capabilities of modern terminals.

%prep
%setup -q

%build
make build

%install
rm -rf %{buildroot}
install -Dm0755 micro %{buildroot}%{_bindir}/micro

%files
%license LICENSE
%{_bindir}/micro

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.0.14-1
- Initial Tizen64 RPM spec for micro.
