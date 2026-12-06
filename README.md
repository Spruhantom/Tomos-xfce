# TomOS XFCE

A TomOS desktop edition built around XFCE 4 on the TomOS Ubuntu base, with the established neon identity, TomOS Display Manager (TDM), and the Plymouth/GRUB branding from [tom-os-hyperland1](https://github.com/Spruhantom/tom-os-hyperland1).

> **Build status:** bootstrap implementation. The first build target is an amd64 Ubuntu-based live ISO. Hardware boot, installation and TDM integration must pass the documented VM tests before a release is called stable.

## Design

- XFCE 4 desktop with a dark navy and neon-cyan palette, with restrained purple/pink accents.
- TDM from [tomos-tdm1](https://github.com/Spruhantom/tomos-tdm1) as the graphical login manager.
- Reuse the Plymouth logo/theme and GRUB artwork from the Hyperland build; do not redraw or substitute the brand assets.
- A keyboard-first neon TUI for build/installation choices and progress.
- Keep the XFCE edition independent of the Hyperland edition; shared assets are fetched from its upstream repository at a pinned revision.

## Build host

Ubuntu 24.04+ or Debian 13+, amd64, with sudo access and a working internet connection. The build creates a disposable root filesystem and ISO workspace; it does not replace the host desktop or display manager.

Install host tools:

```sh
sudo apt-get update
sudo apt-get install -y git curl debootstrap xorriso squashfs-tools   grub-pc-bin grub-efi-amd64-bin mtools dosfstools rsync zstd   python3 qemu-system-x86 ovmf
```

Build:

```sh
git clone https://github.com/Spruhantom/Tomos-xfce.git
cd Tomos-xfce
./build.sh
```

The ISO and SHA-256 manifest are written to `out/`.

## TUI builder

```sh
./tomos-xfce
```

The TUI offers build, dependency check, configuration preview, clean and help actions. It is deliberately separate from the installer that runs on the live ISO.

## TDM

TDM is installed from the official TomOS TDM repository. Its upstream installer is run with `--no-enable` during image construction so the build never disables or changes the host's display manager. The target image is configured to start greetd/TDM on first boot.

## Boot artwork

The build fetches the Hyperland repository at `TOMOS_HYPERLAND_REF` (default: `main`) and copies the existing Plymouth theme and GRUB theme assets into the XFCE image. Asset paths are checked and the build stops rather than silently shipping a different logo if the upstream layout changes.

## Safety

- Never run the image's TDM installer on the build host.
- No host display-manager services are enabled, disabled or stopped.
- Destructive disk installation is not performed by the build TUI.
- Always test the ISO in QEMU before writing it to USB or installing it to hardware.

## Current scope

The repository is being bootstrapped. The first milestone is a reproducible live image with XFCE, the correct TDM login path, and the original Hyperland boot artwork. A guided disk installer and hardware-specific validation follow once the live image boots reliably.
