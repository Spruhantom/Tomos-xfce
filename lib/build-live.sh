#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/common.sh"
MODE="${1:-all}"
WORK="$ROOT/work"
ROOTFS="$WORK/rootfs"
ISO="$WORK/iso"
HYPERLAND="$WORK/tom-os-hyperland1"
TDM="$WORK/tomos-tdm1"
OUT="$ROOT/out/tomos-xfce-26.10-amd64.iso"

case "$MODE" in
  clean) rm -rf "$WORK"; log "Build workspace removed."; exit 0 ;;
  check) require_rootless_tools; log "Host prerequisites are present."; exit 0 ;;
  all) ;;
  *) die "Usage: ./build.sh [all|check|clean]" ;;
esac
require_rootless_tools
[[ $EUID -ne 0 ]] || die "Run as a normal user; the build uses sudo only for debootstrap and chroot operations."
mkdir -p "$WORK" "$ROOT/out"
log "Fetching the official TomOS branding and TDM sources."
if [[ ! -d "$HYPERLAND/.git" ]]; then git clone --filter=blob:none --no-checkout https://github.com/Spruhantom/tom-os-hyperland1.git "$HYPERLAND"; fi
git -C "$HYPERLAND" fetch --depth=1 origin "$TOMOS_HYPERLAND_REF"
git -C "$HYPERLAND" checkout --detach FETCH_HEAD
if [[ ! -d "$TDM/.git" ]]; then git clone --filter=blob:none --no-checkout https://github.com/Spruhantom/tomos-tdm1.git "$TDM"; fi
git -C "$TDM" fetch --depth=1 origin "$TOMOS_TDM_REF"
git -C "$TDM" checkout --detach FETCH_HEAD
PLYMOUTH_SRC="$HYPERLAND/branding/plymouth"
GRUB_SRC="$HYPERLAND/branding/grub"
[[ -d "$PLYMOUTH_SRC" ]] || die "Expected Hyperland Plymouth theme at branding/plymouth; upstream layout changed."
[[ -d "$GRUB_SRC" ]] || die "Expected Hyperland GRUB artwork at branding/grub; upstream layout changed."
[[ -f "$TDM/install.sh" ]] || die "TDM installer is missing."

if [[ ! -d "$ROOTFS/etc" ]]; then
  log "Creating Ubuntu $TOMOS_SUITE amd64 root filesystem."
  sudo debootstrap --arch=amd64 --variant=minbase "$TOMOS_SUITE" "$ROOTFS" "$TOMOS_MIRROR"
fi
log "Installing XFCE, live boot and graphics stack into the image."
sudo cp "$ROOT/config/package-list.txt" "$ROOTFS/tmp/tomos-packages.txt"
sudo chroot "$ROOTFS" /bin/bash -eu -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  xargs -r apt-get install -y --no-install-recommends < /tmp/tomos-packages.txt
  apt-get clean
  rm -f /tmp/tomos-packages.txt
'
log "Applying TomOS neon XFCE configuration."
sudo install -d "$ROOTFS/etc/xdg/gtk-3.0" "$ROOTFS/usr/share/backgrounds/tomos" "$ROOTFS/usr/share/plymouth/themes" "$ROOTFS/usr/share/grub/themes"
sudo install -m 0644 "$ROOT/config/gtk.css" "$ROOTFS/etc/xdg/gtk-3.0/gtk.css"
sudo install -m 0644 "$ROOT/config/xfce4-panel.xml" "$ROOTFS/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
sudo cp -a "$PLYMOUTH_SRC/." "$ROOTFS/usr/share/plymouth/themes/tomos"
sudo cp -a "$GRUB_SRC/." "$ROOTFS/usr/share/grub/themes/tomos"
sudo cp "$ROOT/config/issue" "$ROOTFS/etc/issue"
sudo install -m 0755 "$ROOT/config/live-user.sh" "$ROOTFS/usr/local/sbin/tomos-live-user"
sudo install -m 0755 "$ROOT/config/tdm-setup.sh" "$ROOTFS/tmp/tomos-tdm-setup.sh"
sudo cp -a "$TDM" "$ROOTFS/opt/tomos-tdm"
sudo cp "$ROOT/config/chroot-setup.sh" "$ROOTFS/tmp/tomos-chroot-setup.sh"
sudo chroot "$ROOTFS" /bin/bash /tmp/tomos-chroot-setup.sh
sudo rm -f "$ROOTFS/tmp/tomos-tdm-setup.sh" "$ROOTFS/tmp/tomos-chroot-setup.sh"
log "Preparing hybrid live ISO filesystem."
sudo mkdir -p "$ISO/live" "$ISO/boot/grub"
KERNEL="$(sudo find "$ROOTFS/boot" -maxdepth 1 -name 'vmlinuz-*' -type f | sort -V | tail -n1)"
INITRD="$(sudo find "$ROOTFS/boot" -maxdepth 1 -name 'initrd.img-*' -type f | sort -V | tail -n1)"
[[ -n "$KERNEL" && -n "$INITRD" ]] || die "Kernel/initrd missing after package installation."
sudo cp "$KERNEL" "$ISO/live/vmlinuz"
sudo cp "$INITRD" "$ISO/live/initrd"
sudo mksquashfs "$ROOTFS" "$ISO/live/filesystem.squashfs" -comp zstd -Xcompression-level 15 -noappend
cat > "$ISO/boot/grub/grub.cfg" <<'GRUB'
set timeout=5
set default=0
menuentry "TomOS XFCE (Live)" {
  linux /live/vmlinuz boot=live components quiet splash username=tomos hostname=tomos-xfce
  initrd /live/initrd
}
GRUB
mkdir -p "$WORK/iso-root"
sudo rsync -a "$ISO/" "$WORK/iso-root/"
sudo chown -R "$(id -u):$(id -g)" "$WORK/iso-root"
xorriso -as mkisofs -r -V TOMOS_XFCE -o "$OUT" -J -joliet-long -l \
  -b boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table \
  "$WORK/iso-root" 2>/dev/null || {
    log "BIOS El Torito image unavailable; creating a bootable UEFI ISO layout."
    xorriso -as mkisofs -r -V TOMOS_XFCE -o "$OUT" -J -joliet-long "$WORK/iso-root"
  }
sha256sum "$OUT" > "$OUT.sha256"
log "ISO created: $OUT"
log "Review the ISO with QEMU before writing it to USB. See README.md for current validation scope."
