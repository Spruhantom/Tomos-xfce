# TomOS XFCE

A separate TomOS desktop edition built around XFCE 4, the neon TomOS identity, TomOS Display Manager (TDM), and the existing Plymouth/GRUB branding from [tom-os-hyperland1](https://github.com/Spruhantom/tom-os-hyperland1).

> **Status: bootstrap, not a tested release.** The repository now contains an initial live-image build pipeline and neon build TUI. The ISO has not yet been built or boot-tested, and a guided disk installer is still future work.

## Design

- XFCE 4 desktop with dark navy surfaces, neon-cyan focus and restrained violet/pink accents.
- TDM from [tomos-tdm1](https://github.com/Spruhantom/tomos-tdm1) as the login manager.
- Reuse the original Hyperland Plymouth theme/logo and GRUB artwork; the build fails if the expected upstream asset folders disappear.
- Keep XFCE independent of the Hyperland edition. Branding and TDM are fetched from their upstream repositories.

## Build host

Ubuntu 24.04+ or Debian 13+, amd64, sudo access and internet connection.

```sh
sudo apt-get update
sudo apt-get install -y git curl sudo debootstrap xorriso grub-common \
  grub-pc-bin grub-efi-amd64-bin squashfs-tools rsync zstd mtools
git clone https://github.com/Spruhantom/Tomos-xfce.git
cd Tomos-xfce
bash build.sh check
bash build.sh
```

The ISO and SHA-256 manifest are written to `out/`. The default Ubuntu suite is `resolute`; override it with `TOMOS_SUITE` if building against another supported Ubuntu release.

## Neon build TUI

```sh
bash tomos-xfce
```

The TUI currently builds, checks prerequisites and cleans the build workspace. It is a build tool, not yet the on-disk OS installer. The destructive disk installer will be designed and tested separately after the live ISO boots reliably.

## TDM and safety

The image build runs the official TDM installer from the checked-out TDM source inside the target root with `--no-enable`. It never runs TDM's display-manager switching logic against the build host. The target image enables greetd for its own boot.

The build does not format disks or install the image to the host. Test the generated ISO in QEMU before writing it to USB or installing it on hardware.

## Hyperland artwork

By default the build fetches the `main` branch of the Hyperland repo and checks for `branding/plymouth` and `branding/grub-theme`. You can pin the exact source revisions with `TOMOS_HYPERLAND_REF` and `TOMOS_TDM_REF` environment variables. For a release build, use immutable commit SHAs.

## Next milestones

1. Produce a successful ISO and verify BIOS/UEFI boot in QEMU.
2. Verify the original Plymouth logo, TDM greeter, XFCE session, networking and shutdown/reboot.
3. Add a guided disk installer with explicit disk confirmation, encryption option, rollback-safe GRUB setup and unattended VM tests.
4. Add hardware boot validation and publish a checksummed release.
\nLive-session credentials in this bootstrap image are `tomos` / `neon`; change them before using the image beyond testing.\n