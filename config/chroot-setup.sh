#!/usr/bin/env bash
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
# The TDM upstream installer is deliberately invoked inside the target root,
# never on the build host. --no-enable prevents it changing host display managers.
cd /opt/tomos-tdm
bash ./install.sh --no-enable
id tomos >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo,audio,video,plugdev tomos
echo 'tomos:neon' | chpasswd
install -d -m 0755 /etc/tdm
if [[ ! -f /etc/tdm/greeter.conf ]]; then
cat > /etc/tdm/greeter.conf <<'CONF'
theme = neon
title = TOM OS XFCE
subtitle = Welcome to TomOS
brand = TOM OS
default_session = XFCE
remember = true
show_users = true
show_power = true
scale = auto
clock_format = %H:%M
date_format = %A %e %B
CONF
fi
# Keep TDM's supported installer/service layout; do not replace its greetd config.
systemctl enable greetd.service
systemctl disable lightdm.service 2>/dev/null || true
# XFCE is the default desktop session selected by TDM.
install -d /usr/share/xsessions
cat > /usr/share/xsessions/xfce.desktop <<'DESKTOP'
[Desktop Entry]
Name=XFCE
Comment=TomOS XFCE desktop
Exec=startxfce4
TryExec=startxfce4
Type=Application
DesktopNames=XFCE
DESKTOP
plymouth-set-default-theme -R tomos || true
update-grub || true
