#!/usr/bin/env bash
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
# Install from the checked-out TDM source in the target root. Never run the
# installer against the build host. --no-enable leaves service activation to us.
cd /opt/tomos-tdm
TDM_SOURCE_DIR=/opt/tomos-tdm bash ./install.sh --no-enable --from-source
id tomos >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo,audio,video,plugdev tomos
printf '%s\\n' 'tomos:neon' | chpasswd
install -d -m 0755 /etc/tdm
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
systemctl --root=/ enable greetd.service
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
plymouth-set-default-theme -R tomos
THEME_FILE="$(find /usr/share/tomos/grub-theme -maxdepth 2 -type f \( -name theme.txt -o -name theme.cfg \) | head -n1)"
if [[ -n "$THEME_FILE" ]]; then
  sed -i '/^GRUB_THEME=/d' /etc/default/grub
  printf 'GRUB_THEME="%s"\n' "$THEME_FILE" >> /etc/default/grub
  update-grub
fi
