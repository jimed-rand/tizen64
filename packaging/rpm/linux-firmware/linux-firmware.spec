Name:           linux-firmware
Version:        20261124
Release:        1%{?dist}
Summary:        Monolithic redistributable Linux firmware package for Tizen64 (Ubuntu LTS-style)
License:        GPL-1.0-or-later AND GPL-2.0-or-later AND MIT AND Redistributable, no modification permitted
URL:            https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git
Source0:        https://cdn.kernel.org/pub/linux/kernel/firmware/%{name}-%{version}.tar.xz
BuildArch:      noarch

BuildRequires:  make
BuildRequires:  python3

# Single monolithic package (unlike Fedora's dozens of split *-firmware subpackages),
# modeled after older Ubuntu LTS linux-firmware packaging.
Provides:       firmware-linux = %{version}-%{release}
Provides:       kernel-firmware = %{version}-%{release}

%description
All redistributable firmware blobs from the upstream linux-firmware tree
bundled in a single noarch RPM (older Ubuntu LTS-style monolithic packaging)
for bare-metal PC hardware support on Tizen64 (Wi-Fi, Bluetooth, GPU, NIC,
audio DSP, NVMe/storage). Built manually in the Phase 2 rpmbuild stage; no
external distro repos are added to target images.

%prep
%setup -q

%build
# Upstream firmware files are redistributable prebuilt blobs.

%install
rm -rf %{buildroot}
make install DESTDIR=%{buildroot} FIRMWAREDIR=/lib/firmware

%files
%license WHENCE LICEN*
/lib/firmware/*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 20261124-1
- Switch to verified upstream tarball 20261124 and monolithic Ubuntu LTS-style packaging.
