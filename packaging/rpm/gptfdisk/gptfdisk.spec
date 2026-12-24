%global debug_package %{nil}

Name:           gptfdisk
Version:        1.0.10
Release:        1%{?dist}
Summary:        GPT fdisk (gdisk, cgdisk, sgdisk, fixparts)
License:        GPL-2.0-or-later
URL:            https://www.rodsbooks.com/gdisk/
Source0:        https://downloads.sourceforge.net/project/gptfdisk/gptfdisk/%{version}/%{name}-%{version}.tar.gz

BuildRequires:  gcc-c++
BuildRequires:  make
BuildRequires:  libuuid-devel
BuildRequires:  ncurses-devel
BuildRequires:  popt-devel

%description
GPT fdisk is a disk partitioning tool loosely modeled on Linux fdisk, used for
modifying GUID Partition Table (GPT) disks.

%prep
%setup -q

%build
make -j"$(nproc)"

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}%{_sbindir} %{buildroot}%{_mandir}/man8
for b in gdisk cgdisk sgdisk fixparts; do
    install -m 0755 "$b" "%{buildroot}%{_sbindir}/$b"
    install -m 0644 "$b.8" "%{buildroot}%{_mandir}/man8/$b.8"
done

%files
%license COPYING
%{_sbindir}/gdisk
%{_sbindir}/cgdisk
%{_sbindir}/sgdisk
%{_sbindir}/fixparts
%{_mandir}/man8/*.8*

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.0.10-1
- Initial Tizen64 RPM spec for gptfdisk.
