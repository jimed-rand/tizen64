%global debug_package %{nil}

Name:           grub2
Version:        2.12
Release:        1%{?dist}
Summary:        Bootloader with support for Linux, Multiboot, BIOS (i386-pc) and UEFI (x86_64-efi)
License:        GPL-3.0-or-later
URL:            https://www.gnu.org/software/grub/
Source0:        https://ftpmirror.gnu.org/gnu/grub/grub-%{version}.tar.xz

BuildRequires:  bison
BuildRequires:  flex
BuildRequires:  gcc
BuildRequires:  gettext-tools
BuildRequires:  make
BuildRequires:  python3
BuildRequires:  xz-devel

Provides:       grub = %{version}-%{release}

%description
GNU GRUB2 built natively for Tizen64 with both Legacy BIOS (i386-pc) and UEFI
(x86_64-efi) targets so grub2-install and grub2-mkconfig work directly inside
the target OS without relying solely on the builder container.

%prep
%setup -q -n grub-%{version}
# GRUB 2.12 tarball omits extra_deps.lst needed by bootstrap/configure
echo "depends bli part_gpt" > grub-core/extra_deps.lst

%build
mkdir -p build-bios build-efi

pushd build-bios
../configure \
    --prefix=/usr \
    --sysconfdir=/etc \
    --with-platform=pc \
    --target=i386 \
    --disable-werror \
    --disable-grub-emu-usb \
    --disable-efiemu \
    --program-transform-name=s,grub,grub2,
make -j"$(nproc)"
popd

pushd build-efi
../configure \
    --prefix=/usr \
    --sysconfdir=/etc \
    --with-platform=efi \
    --target=x86_64 \
    --disable-werror \
    --disable-grub-emu-usb \
    --disable-efiemu \
    --program-transform-name=s,grub,grub2,
make -j"$(nproc)"
popd

%install
rm -rf %{buildroot}
make -C build-bios DESTDIR=%{buildroot} install
make -C build-efi DESTDIR=%{buildroot} install
rm -rf %{buildroot}%{_infodir} %{buildroot}%{_datadir}/locale

%files
%license COPYING
%{_bindir}/grub2-*
%{_sbindir}/grub2-*
%{_prefix}/lib/grub
%{_sysconfdir}/grub.d
%{_sysconfdir}/bash_completion.d
%{_datadir}/grub

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 2.12-1
- Initial Wave 2B native target GRUB2 RPM spec (i386-pc + x86_64-efi).
