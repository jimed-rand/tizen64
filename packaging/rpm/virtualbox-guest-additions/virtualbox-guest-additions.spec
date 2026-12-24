%global debug_package %{nil}

Name:           virtualbox-guest-additions
Version:        7.1.4
Release:        1%{?dist}
Summary:        VirtualBox guest integration config & systemd helpers (uses kernel-tizen64 modules)
License:        GPL-2.0-or-later
URL:            https://www.virtualbox.org/
BuildArch:      noarch

# Kernel modules (vboxguest, vboxsf, vboxvideo) are compiled directly into
# kernel-tizen64 (CONFIG_VBOXGUEST=m, CONFIG_VBOXSF_FS=m, CONFIG_DRM_VBOXVIDEO=m).
Provides:       virtualbox-guest-utils = %{version}-%{release}

%description
Integrates VirtualBox guest support in Tizen64 using the in-tree vboxguest,
vboxsf, and vboxvideo modules provided by kernel-tizen64. Autoloads the modules
when running under VirtualBox.

%prep
# Pure systemd/modules-load integration package; no source tarball needed.

%build
# Kernel-side drivers live in kernel-tizen64.

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}%{_prefix}/lib/modules-load.d
cat > %{buildroot}%{_prefix}/lib/modules-load.d/virtualbox-guest.conf <<'MODS'
# In-tree VirtualBox guest kernel modules (provided by kernel-tizen64)
vboxguest
vboxsf
vboxvideo
MODS
mkdir -p %{buildroot}%{_sysconfdir}/systemd/system
cat > %{buildroot}%{_sysconfdir}/systemd/system/vbox-guest-modules.service <<'UNIT'
[Unit]
Description=Load VirtualBox guest kernel modules
ConditionVirtualization=oracle
DefaultDependencies=no
After=systemd-modules-load.service

[Service]
Type=oneshot
ExecStart=/sbin/modprobe -a vboxguest vboxsf vboxvideo
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
UNIT

%files
%{_prefix}/lib/modules-load.d/virtualbox-guest.conf
%{_sysconfdir}/systemd/system/vbox-guest-modules.service

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 7.1.4-1
- Initial Tizen64 VirtualBox guest integration RPM (uses kernel-tizen64 in-tree modules).
