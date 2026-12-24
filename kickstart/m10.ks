# Tizen64 Experimental — Official MIC Kickstart (Track 1: Tizen 10.0 Milestone / m10)
# Pure Tizen ONLY (download.tizen.org). Uses the same package set and partition layout as kiwi/m10/config.xml.
lang en_US.UTF-8
keyboard us
timezone --utc UTC
rootpw tizen
user --name=tizen --password=tizen --groups=tizen,wheel --shell=/bin/bash

part /boot/efi --size=512 --ondisk=sda --fstype=vfat
part swap --size=4096 --ondisk=sda
part / --size=27500 --ondisk=sda --fstype=ext4

repo --name=tizen64-local --baseurl=file:///workspace/out/rpms/repo/m10/ --priority=1
repo --name=tizen-10-base --baseurl=https://download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/Tizen-10.0-Base/latest/repos/standard/packages/ --ssl_verify=yes
repo --name=tizen-10-unified --baseurl=https://download.tizen.org/releases/milestone/TIZEN/Tizen-10.0/Tizen-10.0-Unified/latest/repos/standard/packages/ --ssl_verify=yes

bootloader --append="console=tty0 console=ttyS0,115200n8 rw ibt=off audit=0"

%packages
filesystem
tizen-release
systemd
dbus
pam
shadow-utils
sudo
ca-certificates
ca-certificates-tizen
tzdata
kbd
kernel-tizen64
kernel-tizen64-headers
initrd
linux-firmware
tizen-gnu-linux-compat
nano
htop
fastfetch
micro
git
wget
tmux
screen
tree
pciutils
gptfdisk
ncdu
traceroute
xfsprogs
snapper
libndp
jansson
libmbim
libqmi
ModemManager
NetworkManager
grub2
dracut
appstream
ostree
xdg-dbus-proxy
flatpak
qemu-guest-agent
open-vm-tools
virtualbox-guest-additions
rpm
zypper
gpg2
docker-engine
e2fsprogs
btrfs-progs
dosfstools
parted
cryptsetup
connman
wpa_supplicant
iw
bluez
iproute2
iputils
iptables
net-tools
pulseaudio
pulseaudio-utils
alsa-utils
bash
coreutils
util-linux
procps-ng
findutils
grep
gawk
sed
diffutils
patch
less
ncurses-utils
file
which
ed
openssh
curl
rsync
%end
