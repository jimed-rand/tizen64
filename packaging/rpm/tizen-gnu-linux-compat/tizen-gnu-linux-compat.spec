Name:           tizen-gnu-linux-compat
Version:        1.0.0
Release:        1%{?dist}
Summary:        Tizen GNU/Linux compatibility overlay and container-bridge tooling
License:        GPL-2.0-or-later AND GPL-3.0-only
URL:            https://github.com/jimed-rand/tizen64
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch

%description
Packages the shared Tizen64 overlay/tizen-gnu-linux/ directory into a native
RPM for KIWI, MIC, and GBS parity. Includes systemd drop-ins (no-SMACK
tmp.mount, connman --nodnsproxy), D-Bus policy, pre-tuned docker-engine
daemon.json, zypper dup-blocker wrapper, SSH/login warning banners,
vendored distrobox 1.8.2.5 (GPL-3.0-only), and the tizen64-box helper.

%prep
%setup -q

%build
# Pure configuration and POSIX shell scripts; nothing to compile.

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}

find . -type f | sort | while IFS= read -r rel; do
    rel="${rel#./}"
    dest="%{buildroot}/$rel"
    mkdir -p "$(dirname "$dest")"
    mode="0644"
    case "$rel" in
        usr/local/bin/*) mode="0755" ;;
        etc/sudoers.d/*) mode="0440" ;;
    esac
    install -m "$mode" "$rel" "$dest"
done

%post
# Keep GNU/Linux systemd aliases aligned with Tizen's docker-engine units.
if [ -f /usr/lib/systemd/system/docker-engine.service ]; then
    ln -sf /usr/lib/systemd/system/docker-engine.service /etc/systemd/system/docker.service
fi
if [ -f /usr/lib/systemd/system/docker-engine.socket ]; then
    ln -sf /usr/lib/systemd/system/docker-engine.socket /etc/systemd/system/docker.socket
fi
# Ensure connmand/connmanctl are executable by root and non-root CLI users.
for bin in /usr/bin/connmanctl /usr/bin/connmand; do
    [ -f "$bin" ] && chmod 0755 "$bin" || true
done

%files
%config(noreplace) /etc/dbus-1/system.d/connman-tizen-user.conf
%config(noreplace) /etc/docker/daemon.json
%config(noreplace) /etc/issue
%config(noreplace) /etc/issue.net
%config(noreplace) /etc/motd
%config(noreplace) /etc/os-release
%config(noreplace) /etc/profile.d/tizen-gnu-linux.sh
%config(noreplace) /etc/resolv.conf
%config(noreplace) /etc/ssh/sshd_config.d/10-tizen64.conf
%config(noreplace) %attr(0440,root,root) /etc/sudoers.d/tizen
%config(noreplace) /etc/systemd/system/connman.service.d/no-dnsproxy.conf
%config(noreplace) /etc/systemd/system/tmp.mount.d/no-smack.conf
/usr/local/bin/distrobox*
/usr/local/bin/tizen64-box
/usr/local/bin/zypper

%changelog
* Thu Dec 24 2026 Tizen64 Community <tizen64@example.invalid> - 1.0.0-1
- Initial native RPM packaging of overlay/tizen-gnu-linux/ (Phase 2).
