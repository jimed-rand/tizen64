%global debug_package %{nil}

Name:           fastfetch
Version:        2.41.0
Release:        1%{?dist}
Summary:        Fast, lightweight system information tool
License:        MIT
URL:            https://github.com/fastfetch-cli/fastfetch
Source0:        https://github.com/fastfetch-cli/fastfetch/archive/refs/tags/%{version}.tar.gz

BuildRequires:  cmake
BuildRequires:  gcc
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config

%description
Fastfetch is a neofetch-like system information tool written mainly in C for
performance and customizability.

%prep
%setup -q

%build
cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel

%install
DESTDIR=%{buildroot} cmake --install build

%files
%license LICENSE
%{_bindir}/fastfetch
%{_bindir}/flashfetch
%{_datadir}/fastfetch
%{_datadir}/bash-completion/completions/fastfetch
%{_datadir}/fish/vendor_completions.d/fastfetch.fish
%{_datadir}/zsh/site-functions/_fastfetch
%{_mandir}/man1/fastfetch.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.41.0-1
- Initial Tizen64 RPM spec for fastfetch.
