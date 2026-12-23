#!/bin/bash
# Post-install configuration for Tizen64 Experimental (Track 1 — Tizen 10.0 Milestone)
set -euo pipefail

echo "=== Tizen64 Experimental (M10) config.sh ==="

# 1. Users & Auth: tizen/tizen with sudo + root enabled for recovery
if ! id -u tizen >/dev/null 2>&1; then
    useradd -m -s /bin/bash tizen
fi
echo "tizen:tizen" | chpasswd
echo "root:tizen" | chpasswd

mkdir -p /etc/sudoers.d
cat > /etc/sudoers.d/tizen <<'EOF'
tizen ALL=(ALL:ALL) ALL
EOF
chmod 0440 /etc/sudoers.d/tizen

# 2. Standard GNU/Linux systemd multi-user target + tty1 login (no GUI)
systemctl set-default multi-user.target || true
systemctl enable getty@tty1.service || true

# 3. Enable SSH, ConnMan, and Docker (Tizen uses docker-engine.{socket,service})
systemctl enable sshd.service || systemctl enable openssh.service || true
systemctl enable connman.service || true
systemctl enable docker-engine.socket || systemctl enable docker.socket || true
systemctl enable docker-engine.service || systemctl enable docker.service || true
if [ -f /usr/lib/systemd/system/docker-engine.service ]; then
    ln -sf /usr/lib/systemd/system/docker-engine.service /etc/systemd/system/docker.service
fi
if [ -f /usr/lib/systemd/system/docker-engine.socket ]; then
    ln -sf /usr/lib/systemd/system/docker-engine.socket /etc/systemd/system/docker.socket
fi
if getent group docker >/dev/null 2>&1; then
    usermod -aG docker tizen || true
fi

# 3b. Install Distrobox (pure POSIX shell tool -> /usr/local, zero external RPM repos)
if command -v curl >/dev/null 2>&1; then
    echo "--- Installing Distrobox into /usr/local ---"
    curl -fsSL https://raw.githubusercontent.com/89luca89/distrobox/main/install | sh -s -- --prefix /usr/local || \
        echo "WARNING: Distrobox install failed (offline or blocked); install post-boot."
fi

# 3c. Verify systemd-nspawn (Tizen 10 has no separate systemd-container RPM)
if command -v systemd-nspawn >/dev/null 2>&1; then
    echo "--- systemd-nspawn found: $(command -v systemd-nspawn) ---"
    systemctl enable machines.target || true
else
    echo "WARNING: systemd-nspawn binary not bundled in Tizen's systemd RPM."
fi

# 4. Basic hostname & /etc/mtab (/etc/hosts is provided via kiwi/m10/root/etc/hosts overlay)
echo "tizen64-exp-m10" > /etc/hostname
ln -sf /proc/self/mounts /etc/mtab

# 4b. Drop smackfsroot from tmp.mount when SMACK is disabled (fixes systemd-logind & /tmp)
mkdir -p /etc/systemd/system/tmp.mount.d
cat > /etc/systemd/system/tmp.mount.d/no-smack.conf <<'EOF'
[Mount]
Options=mode=1777,strictatime,nosuid,nodev
EOF

# 5. Assert pure-Tizen repo policy in target rootfs
if [ -d /etc/zypp/repos.d ]; then
    echo "--- Checking /etc/zypp/repos.d ---"
    grep -rn '^baseurl=' /etc/zypp/repos.d/ || true
fi

# 6. Confirm vim is not present
if rpm -q vim >/dev/null 2>&1; then
    echo "WARNING: vim was pulled as a dependency!"
fi

echo "=== config.sh complete ==="
