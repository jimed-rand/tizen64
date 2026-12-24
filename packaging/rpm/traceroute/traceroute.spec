%global debug_package %{nil}

Name:           traceroute
Version:        2.1.6
Release:        1%{?dist}
Summary:        Trace the route packets take over an IP network
License:        GPL-2.0-or-later
URL:            https://traceroute.sourceforge.net/
Source0:        https://downloads.sourceforge.net/project/traceroute/traceroute/traceroute-%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc
BuildRequires:  make

%description
The traceroute utility displays the route used by IP packets on their way to a
specified network (or Internet) host.

%prep
%setup -q

%build
make -j"$(nproc)"

%install
rm -rf %{buildroot}
make prefix=/usr DESTDIR=%{buildroot} install
ln -sf traceroute %{buildroot}%{_bindir}/traceroute6

%files
%license COPYING COPYING.LIB
%{_bindir}/traceroute
%{_bindir}/traceroute6
%{_mandir}/man8/traceroute.8*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.1.6-1
- Initial Tizen64 RPM spec for traceroute.
