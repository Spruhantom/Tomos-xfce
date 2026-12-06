# TomOS XFCE

TomOS XFCE is the XFCE edition of TomOS, built from the **same official Ubuntu Base 26.04 archive and apt setup as TomOS Hyperland**. It shares the base system while replacing the Hyprland/Quickshell desktop profile with XFCE.

## Shared foundation

- Official Ubuntu Base 26.04 amd64 archive from cdimage.ubuntu.com
- Ubuntu Resolute apt suite and Hyperland-style mirror fallback
- Shared kernel, live boot, graphics, audio, networking, hardware and utility packages
- Original Plymouth boot logo/theme and GRUB artwork from [tom-os-hyperland1](https://github.com/Spruhantom/tom-os-hyperland1)
- TomOS Display Manager from [tomos-tdm1](https://github.com/Spruhantom/tomos-tdm1)

## XFCE edition changes

The package profile replaces Hyprland, Quickshell, Caelestia and their Wayland-only tools with XFCE 4, Thunar, Whisker menu, XFCE panel/session/settings, X11 session support and GTK applications. Common base utilities and hardware support remain shared.

## Build

On an Ubuntu/Debian amd64 host:

```sh
sudo apt update
sudo apt install -y git curl sudo tar xorriso grub-common grub-pc-bin grub-efi-amd64-bin squashfs-tools rsync zstd mtools librsvg2-bin
git clone https://github.com/Spruhantom/Tomos-xfce.git
cd Tomos-xfce
bash build.sh check
bash build.sh
```

The ISO is written to `out/tomos-xfce-26.04-amd64.iso` with a SHA-256 manifest. The build caches the official Ubuntu Base archive and fetches the Hyperland and TDM source repositories. Pin `TOMOS_HYPERLAND_REF` and `TOMOS_TDM_REF` to immutable commit SHAs for reproducible release builds.

## Neon TUI

Run `bash tomos-xfce` for the neon terminal build menu. The TUI invokes the same build script.

## Validation status

The root filesystem now uses the same Ubuntu Base archive approach as Hyperland, with a separate XFCE package manifest. The full ISO still needs to be built and tested in BIOS and UEFI QEMU before release. A guided disk installer is a later milestone; this build process does not write to host disks.
