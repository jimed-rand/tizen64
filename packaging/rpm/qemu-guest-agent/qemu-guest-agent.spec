%global debug_package %{nil}

Name:           qemu-guest-agent
Version:        9.2.0
Release:        1%{?dist}
Summary:        QEMU Guest Agent daemon for QEMU/KVM virtual machines
License:        GPL-2.0-or-later
URL:            https://www.qemu.org/
Source0:        https://download.qemu.org/qemu-%{version}.tar.xz

BuildRequires:  gcc
BuildRequires:  glib2-devel
BuildRequires:  make
BuildRequires:  meson
BuildRequires:  ninja
BuildRequires:  pkgconf-pkg-config
BuildRequires:  python3
BuildRequires:  python3-distlib

%description
QEMU Guest Agent (qemu-ga) runs inside QEMU/KVM guests to allow the host to
issue commands such as filesystem freeze/thaw, clean shutdown, and IP reporting.

%prep
%setup -q -n qemu-%{version}

%build
./configure \
    --prefix=/usr \
    --sysconfdir=/etc \
    --localstatedir=/var \
    --disable-system \
    --disable-user \
    --disable-docs \
    --disable-tools \
    --enable-guest-agent
make -j"$(nproc)" qga/qemu-ga

%install
rm -rf %{buildroot}
install -Dm0755 build/qga/qemu-ga %{buildroot}%{_bindir}/qemu-ga
mkdir -p %{buildroot}%{_unitdir}
cat > %{buildroot}%{_unitdir}/qemu-guest-agent.service <<'UNIT'
[Unit]
Description=QEMU Guest Agent
BindsTo=dev-virtio\x2dports-org.qemu.guest_agent.0.device
After=dev-virtio\x2dports-org.qemu.guest_agent.0.device

[Service]
ExecStart=/usr/bin/qemu-ga
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
UNIT

%files
%license COPYING
%{_bindir}/qemu-ga
%{_unitdir}/qemu-guest-agent.service

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 9.2.0-1
- Initial Tizen64 RPM spec for qemu-guest-agent.
