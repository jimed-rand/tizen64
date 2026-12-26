%global debug_package %{nil}

Name:           xdg-dbus-proxy
Version:        0.1.6
Release:        1%{?dist}
Summary:        Filtering proxy for D-Bus connections
License:        LGPL-2.1-or-later
URL:            https://github.com/flatpak/xdg-dbus-proxy
Source0:        https://github.com/flatpak/xdg-dbus-proxy/releases/download/%{version}/%{name}-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config

%description
xdg-dbus-proxy is a filtering proxy for D-Bus connections used by Flatpak to
restrict sandboxed application access to session and system D-Bus services.

%prep
%setup -q

%build
meson setup build --prefix=/usr --libdir=%{_libdir} -Dman=disabled
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%files
%license COPYING
%{_bindir}/xdg-dbus-proxy

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 0.1.6-1
- Initial Flatpak dependency RPM spec for xdg-dbus-proxy.
