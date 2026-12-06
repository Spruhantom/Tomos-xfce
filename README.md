# TomOS XFCE

TomOS XFCE is an independent TomOS desktop edition built on the official Ubuntu Base 26.04 amd64 archive. It uses XFCE 4, Xorg and TomOS Display Manager (TDM).

## Included

- XFCE 4 desktop, Thunar, Whisker menu and XFCE panel/settings
- TomOS neon GTK styling, panel layout, icons and fonts
- Locally versioned TomOS logo, Plymouth animation and GRUB artwork
- TDM login manager
- Shared Ubuntu kernel, live boot, graphics, audio, networking and hardware support
- XFCE window-manager compositing configured for GLX VSync

This repository does not fetch or install Hyperland/Hyprland, Caelestia Shell, or the TomOS disk installer. The TomOS boot artwork is stored locally in `branding/`, so the build has no dependency on the Hyperland repository.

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

The ISO is written to `out/tomos-xfce-26.04-amd64.iso` with a SHA-256 manifest. The build downloads the official Ubuntu Base archive and fetches only the TDM source repository. Pin `TOMOS_TDM_REF` to an immutable commit SHA for reproducible release builds.

## Neon build TUI

Run `bash tomos-xfce` for the terminal build menu. It can build the ISO, check host dependencies, clean generated work files and open this documentation.

## Screen tearing

XFCE's `xfwm4` compositor is enabled with `vblank_mode=glx` and overlay unredirection disabled. This requests GLX vertical synchronisation and avoids a common tearing path. The result depends on the GPU driver and Xorg stack; validate with Intel, AMD and NVIDIA hardware before claiming universal tear-free operation. If a driver does not support GLX sync correctly, a tested driver-specific fallback may be required.

## Validation status

This is a development build pipeline. Shell/XML CI checks do not prove that an ISO boots or that every GPU is tear-free. Run the ISO in BIOS/UEFI QEMU, then test on physical hardware with the TDM login, XFCE session, suspend/resume, multi-monitor output and video playback. No disk installer is included.
