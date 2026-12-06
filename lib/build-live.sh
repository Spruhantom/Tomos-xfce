#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
MODE="${1:-all}"
WORK="$ROOT/work"
ROOTFS="$WORK/rootfs"
ISO="$WORK/iso"
TDM="$WORK/tomos-tdm1"
BRANDING="$ROOT/branding"
OUT="$ROOT/out/tomos-xfce-26.04-amd64.iso"
TOMOS_RELEASE="${TOMOS_RELEASE:-26.04}"
TOMOS_SUITE="${TOMOS_SUITE:-resolute}"
TOMOS_MIRROR="${TOMOS_MIRROR:-http://archive.ubuntu.com/ubuntu}"
BASE_TAR="$WORK/cache/ubuntu-base-$TOMOS_RELEASE-base-amd64.tar.gz"

case "$MODE" in
  clean) rm -rf "$WORK"; log "Build workspace removed."; exit 0 ;;
  check) require_rootless_tools; log "Host prerequisites are present."; exit 0 ;;
  all) ;;
  *) die "Usage: bash build.sh [all|check|clean]" ;;
esac
require_rootless_tools
[[ $EUID -ne 0 ]] || die "Run as a normal user; the build uses sudo only for target-root operations."
mkdir -p "$WORK/cache" "$ROOT/out"

# TomOS XFCE is self-contained. Desktop configuration and boot branding
# are versioned locally in this repository.
for f in "$BRANDING/plymouth/tomos/tomos.plymouth" "$BRANDING/plymouth/tomos/tomos.script" \
         "$BRANDING/grub/grub.cfg" "$BRANDING/grub/theme.txt" \
         "$BRANDING/artwork/tomos-logo.svg" "$BRANDING/artwork/tomos-grub-bg.svg"; do
  [[ -f "$f" ]] || die "Required local TomOS branding file is missing: $f"
done

log "Fetching TomOS Display Manager source."
if [[ ! -d "$TDM/.git" ]]; then
  git clone --filter=blob:none --no-checkout https://github.com/Spruhantom/tomos-tdm1.git "$TDM"
fi
git -C "$TDM" fetch --depth=1 origin "${TOMOS_TDM_REF:-main}"
git -C "$TDM" checkout --detach FETCH_HEAD
TDM_SHA="$(git -C "$TDM" rev-parse HEAD)"
[[ -f "$TDM/install.sh" ]] || die "TDM installer is missing."

# Use the official Ubuntu Base archive as the shared TomOS system foundation.
if [[ ! -s "$BASE_TAR" ]]; then
  log "Downloading official Ubuntu Base $TOMOS_RELEASE amd64 archive."
  curl -fL --retry 3 -o "$BASE_TAR" "https://cdimage.ubuntu.com/ubuntu-base/releases/$TOMOS_RELEASE/release/$(basename "$BASE_TAR")"
fi
if [[ ! -f "$ROOTFS/.tomos-base" ]]; then
  sudo rm -rf "$ROOTFS"
  sudo mkdir -p "$ROOTFS"
  sudo tar --no-same-owner -xzf "$BASE_TAR" -C "$ROOTFS"
  sudo touch "$ROOTFS/.tomos-base"
fi

ARCHIVE="$TOMOS_MIRROR"
mirror_reachable(){ curl -fsS -o /dev/null --max-time 15 "$1/dists/$TOMOS_SUITE/InRelease"; }
if ! mirror_reachable "$ARCHIVE"; then
  for candidate in ${TOMOS_MIRROR_FALLBACKS-"http://mirrors.edge.kernel.org/ubuntu http://azure.archive.ubuntu.com/ubuntu"}; do
    if mirror_reachable "$candidate"; then log "Using reachable mirror $candidate"; ARCHIVE="$candidate"; break; fi
  done
fi
sudo rm -f "$ROOTFS"/etc/apt/sources.list.d/*.sources "$ROOTFS/etc/apt/sources.list"
sudo install -d "$ROOTFS/etc/apt/sources.list.d" "$ROOTFS/etc/apt/apt.conf.d"
sudo tee "$ROOTFS/etc/apt/sources.list.d/tomos.sources" >/dev/null <<EOF
Types: deb
URIs: $ARCHIVE
Suites: $TOMOS_SUITE ${TOMOS_SUITE}-updates ${TOMOS_SUITE}-security
Components: main universe restricted multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
sudo tee "$ROOTFS/etc/apt/apt.conf.d/99tomos" >/dev/null <<'EOF'
APT::Sandbox::User "root";
Acquire::Retries "3";
DPkg::Options { "--force-confdef"; "--force-confold"; };
EOF
sudo tee "$ROOTFS/usr/sbin/policy-rc.d" >/dev/null <<'EOF'
#!/bin/sh
exit 101
EOF
sudo chmod 0755 "$ROOTFS/usr/sbin/policy-rc.d"
sudo cp /etc/resolv.conf "$ROOTFS/etc/resolv.conf" 2>/dev/null || true
# Debian package maintainer scripts need the standard chroot pseudo-filesystems.
# A writable machine-id file is also required by systemd's post-install script.
sudo install -d "$ROOTFS/proc" "$ROOTFS/sys" "$ROOTFS/dev" "$ROOTFS/dev/pts" "$ROOTFS/run"
sudo install -m 0644 /dev/null "$ROOTFS/etc/machine-id"
sudo mount --bind /dev "$ROOTFS/dev"
sudo mount --bind /dev/pts "$ROOTFS/dev/pts"
sudo mount --bind /proc "$ROOTFS/proc"
sudo mount --bind /sys "$ROOTFS/sys"
sudo mount --bind /run "$ROOTFS/run"
sudo cp "$ROOT/config/package-list.txt" "$ROOTFS/tmp/tomos-packages.txt"
log "Installing the XFCE desktop and shared TomOS system packages."
sudo chroot "$ROOTFS" /bin/bash -eu -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  count="$(apt-cache pkgnames | wc -l)"
  [ "$count" -ge 1000 ] || { echo "Ubuntu package index is empty ($count names)" >&2; exit 1; }
  grep -Ev "^[[:space:]]*(#|$)" /tmp/tomos-packages.txt | xargs -r apt-get install -y --no-install-recommends
  apt-get clean
  rm -rf /var/lib/apt/lists/*
'

log "Applying TomOS neon XFCE customisation and tear-reduction settings."
sudo install -d "$ROOTFS/etc/xdg/gtk-3.0" \
  "$ROOTFS/etc/xdg/xfce4/xfconf/xfce-perchannel-xml" \
  "$ROOTFS/usr/share/backgrounds/tomos" \
  "$ROOTFS/usr/share/plymouth/themes/tomos" \
  "$ROOTFS/usr/share/tomos/grub-theme"
sudo install -m 0644 "$ROOT/config/gtk.css" "$ROOTFS/etc/xdg/gtk-3.0/gtk.css"
sudo install -m 0644 "$ROOT/config/xfce4-panel.xml" "$ROOTFS/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
sudo install -m 0644 "$ROOT/config/xfwm4.xml" "$ROOTFS/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml"
sudo cp -a "$BRANDING/plymouth/tomos/." "$ROOTFS/usr/share/plymouth/themes/tomos/"
sudo rsvg-convert -w 512 -h 512 "$BRANDING/artwork/tomos-logo.svg" -o "$ROOTFS/usr/share/plymouth/themes/tomos/logo.png"
sudo rsvg-convert -w 720 -h 4 "$BRANDING/artwork/plymouth-bar.svg" -o "$ROOTFS/usr/share/plymouth/themes/tomos/bar-bg.png"
sudo rsvg-convert -w 120 -h 18 "$BRANDING/artwork/plymouth-scan.svg" -o "$ROOTFS/usr/share/plymouth/themes/tomos/scan.png"
sudo rsvg-convert -w 1920 -h 1080 "$BRANDING/artwork/tomos-grub-bg.svg" -o "$ROOTFS/usr/share/tomos/grub-theme/background.png"
for spec in c:48x48 n:48x8 s:48x8 e:8x48 w:8x48 nw:8x8 ne:8x8 sw:8x8 se:8x8; do
  name="${spec%%:*}"; dim="${spec#*:}"
  sudo rsvg-convert -w "${dim%x*}" -h "${dim#*x}" "$BRANDING/grub/select.svg" -o "$ROOTFS/usr/share/tomos/grub-theme/select_$name.png"
done
sudo cp "$BRANDING/grub/theme.txt" "$ROOTFS/usr/share/tomos/grub-theme/theme.txt"
sudo cp "$BRANDING/issue" "$ROOTFS/etc/issue"
sudo cp "$BRANDING/os-release" "$ROOTFS/etc/os-release"
sudo cp "$BRANDING/os-release" "$ROOTFS/usr/lib/os-release"
sudo cp -a "$TDM" "$ROOTFS/opt/tomos-tdm"
sudo cp "$ROOT/config/chroot-setup.sh" "$ROOTFS/tmp/tomos-chroot-setup.sh"
sudo chroot "$ROOTFS" /bin/bash /tmp/tomos-chroot-setup.sh
sudo rm -f "$ROOTFS/tmp/tomos-chroot-setup.sh" "$ROOTFS/tmp/tomos-packages.txt"
sudo umount "$ROOTFS/run" "$ROOTFS/sys" "$ROOTFS/proc" "$ROOTFS/dev/pts" "$ROOTFS/dev"

log "Preparing the live ISO."
sudo rm -rf "$ISO"
sudo mkdir -p "$ISO/live" "$ISO/boot/grub/themes/tomos" "$ISO/boot/grub/fonts"
KERNEL="$(sudo find "$ROOTFS/boot" -maxdepth 1 -name 'vmlinuz-*' -type f | sort -V | tail -n1)"
INITRD="$(sudo find "$ROOTFS/boot" -maxdepth 1 -name 'initrd.img-*' -type f | sort -V | tail -n1)"
[[ -n "$KERNEL" && -n "$INITRD" ]] || die "Kernel/initrd missing after package installation."
sudo cp "$KERNEL" "$ISO/live/vmlinuz"
sudo cp "$INITRD" "$ISO/live/initrd.img"
sudo mksquashfs "$ROOTFS" "$ISO/live/filesystem.squashfs" -comp zstd -Xcompression-level 15 -noappend
sudo cp "$BRANDING/grub/grub.cfg" "$ISO/boot/grub/grub.cfg"
sudo cp "$BRANDING/grub/theme.txt" "$ISO/boot/grub/themes/tomos/theme.txt"
sudo cp "$ROOTFS/usr/share/tomos/grub-theme/background.png" "$ISO/boot/grub/themes/tomos/background.png"
sudo cp "$ROOTFS/usr/share/tomos/grub-theme"/select_*.png "$ISO/boot/grub/themes/tomos/"
if [[ -f "$ROOTFS/usr/share/grub/unicode.pf2" ]]; then sudo cp "$ROOTFS/usr/share/grub/unicode.pf2" "$ISO/boot/grub/fonts/unicode.pf2"; fi
sudo sed -i 's/hyprland live/tomos xfce live/Ig; s/hyprland/tomos xfce/Ig' "$ISO/boot/grub/grub.cfg"
sudo grub-mkrescue -o "$OUT" "$ISO"
sha256sum "$OUT" > "$OUT.sha256"
printf 'tdm=%s\n' "$TDM_SHA" > "$ROOT/out/tomos-xfce-sources.txt"
log "ISO created: $OUT"
log "Build completion is not a boot-test result. Validate on real graphics drivers before release."
