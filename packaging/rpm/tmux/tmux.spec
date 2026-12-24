%global debug_package %{nil}

Name:           tmux
Version:        3.5a
Release:        1%{?dist}
Summary:        Terminal multiplexer
License:        ISC
URL:            https://github.com/tmux/tmux
Source0:        https://github.com/tmux/tmux/releases/download/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  libevent-devel
BuildRequires:  ncurses-devel
BuildRequires:  pkgconf-pkg-config

%description
tmux is a terminal multiplexer allowing multiple terminal sessions to be
accessed simultaneously in a single window.

%prep
%setup -q

%build
%configure
%make_build

%install
%make_install

%files
%license COPYING
%{_bindir}/tmux
%{_mandir}/man1/tmux.1*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 3.5a-1
- Initial Tizen64 RPM spec for tmux.
