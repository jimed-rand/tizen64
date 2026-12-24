%global debug_package %{nil}

Name:           kernel-tizen64
Version:        6.18.67
Release:        1%{?dist}
Summary:        Custom Linux 6.18 LTS kernel for Tizen64 (replaces emulator-kernel)
License:        GPL-2.0-only
URL:            https://www.kernel.org/
Source0:        https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-%{version}.tar.xz
Source1:        tizen64-gnu-linux.fragment

Provides:       kernel = %{version}-%{release}
Provides:       emulator-kernel = %{version}-%{release}
Obsoletes:      emulator-kernel < %{version}-%{release}
Conflicts:      emulator-kernel

BuildRequires:  bc
BuildRequires:  binutils
BuildRequires:  bison
BuildRequires:  dwarves
BuildRequires:  flex
BuildRequires:  gcc
BuildRequires:  libelf-devel
BuildRequires:  libopenssl-devel
BuildRequires:  make
BuildRequires:  perl
BuildRequires:  python3
BuildRequires:  rsync

%description
Custom Linux 6.18 LTS kernel for Tizen64 Rolling (and optional bootable variant
for M10). Starts from x86_64 defconfig (or extracted emulator-kernel config)
and merges tizen64-gnu-linux.fragment for containers (Docker/overlay2/nspawn),
filesystems (ext4/btrfs/vfat/fuse/squashfs), and standard PC/QEMU hardware.

%package headers
Summary:        Kernel UAPI headers for %{name}
Provides:       kernel-headers = %{version}-%{release}
Provides:       linux-glibc-devel = %{version}-%{release}
Conflicts:      kernel-headers

%description headers
Sanitized Linux UAPI headers installed under /usr/include for building userspace
software and containers against %{name} %{version}.

%prep
%setup -q -n linux-%{version}

%build
if [ -f %{_sourcedir}/emulator-kernel.config ]; then
    cp %{_sourcedir}/emulator-kernel.config .config
else
    make x86_64_defconfig
fi
scripts/kconfig/merge_config.sh -m .config %{SOURCE1}
make olddefconfig
make -j"$(nproc)" bzImage modules

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}/boot %{buildroot}/usr/include
install -m 0644 arch/x86/boot/bzImage %{buildroot}/boot/vmlinuz-%{version}-tizen64
ln -sf vmlinuz-%{version}-tizen64 %{buildroot}/boot/bzImage.x86_64
install -m 0644 System.map %{buildroot}/boot/System.map-%{version}-tizen64
install -m 0644 .config %{buildroot}/boot/config-%{version}-tizen64
make INSTALL_MOD_PATH=%{buildroot} INSTALL_MOD_STRIP=1 modules_install
make INSTALL_HDR_PATH=%{buildroot}/usr headers_install

%files
/boot/vmlinuz-%{version}-tizen64
/boot/bzImage.x86_64
/boot/System.map-%{version}-tizen64
/boot/config-%{version}-tizen64
/lib/modules/%{version}-tizen64

%files headers
/usr/include/*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 6.18.67-1
- Initial Phase 2 custom 6.18 LTS kernel + headers RPM spec.
