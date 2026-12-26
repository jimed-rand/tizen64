%global debug_package %{nil}

Name:           appstream
Version:        1.0.4
Release:        1%{?dist}
Summary:        Tools and libraries to work with AppStream metadata
License:        LGPL-2.1-or-later AND GPL-2.0-or-later
URL:            https://www.freedesktop.org/wiki/Distributions/AppStream/
Source0:        https://www.freedesktop.org/software/appstream/releases/AppStream-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  gperf
BuildRequires:  itstool
BuildRequires:  libcurl-devel
BuildRequires:  libxml2-devel
BuildRequires:  libxslt-tools
BuildRequires:  libyaml-devel
BuildRequires:  libzstd-devel
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config

%description
AppStream provides a cross-distro standard for describing software components
and metadata, required by Flatpak.

%package devel
Summary:        Development files for %{name}
Requires:       %{name} = %{version}-%{release}

%description devel
Headers and pkg-config files for building against libappstream.

%prep
%setup -q -n AppStream-%{version}

%build
meson setup build \
    --prefix=/usr \
    --libdir=%{_libdir} \
    --sysconfdir=/etc \
    -Dapidocs=false \
    -Ddocs=false \
    -Dgir=false \
    -Dstemming=false \
    -Dsystemd=true \
    -Dinstall-docs=false
meson compile -C build

%install
DESTDIR=%{buildroot} meson install -C build

%files
%license COPYING
%{_bindir}/appstreamcli
%{_bindir}/xb-tool
%{_libdir}/libappstream.so.*
%{_libdir}/libxmlb.so.*
%{_datadir}/appstream
%{_datadir}/metainfo
%{_datadir}/gettext
%{_datadir}/locale
%{_datadir}/man/man1/*.1*
%{_libexecdir}/installed-tests
%{_datadir}/installed-tests

%files devel
%{_includedir}/appstream
%{_includedir}/libxmlb-2
%{_libdir}/libxmlb.so
%{_libdir}/pkgconfig/xmlb.pc
%{_libdir}/libappstream.so
%{_libdir}/pkgconfig/appstream.pc

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.0.4-1
- Initial Flatpak dependency RPM spec for AppStream.
