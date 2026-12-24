<div align="center">

# Arch-Davinci

### Arch Linux on Xiaomi Mi 9T

*A Linux desktop, built for a phone.*

<br>

[![Build](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml/badge.svg?branch=mainline-arch)](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml)
![ARM64](https://img.shields.io/badge/ARM64-AArch64-6b7280?style=flat-square)
![KDE Plasma](https://img.shields.io/badge/Desktop-KDE%20Plasma-6b7280?style=flat-square)
![Experimental](https://img.shields.io/badge/Stage-Experimental-d69e36?style=flat-square)

[**Releases**](https://github.com/flinchiks6/Arch-Davinci/releases) · [**Builds**](https://github.com/flinchiks6/Arch-Davinci/actions) · [**Issues**](https://github.com/flinchiks6/Arch-Davinci/issues)

</div>

---

## The idea

Arch-Davinci brings **Arch Linux ARM and KDE Plasma** to the Xiaomi Mi 9T, also known by its device codename **davinci**.

The goal is simple: make the phone feel less like a limited mobile device and more like a small, capable Linux computer. A real Linux userspace, a desktop environment, and hardware support developed around the Snapdragon 730 platform.

This project builds on the work of [mi9t-mainline-linux](https://github.com/SheroAbi/mi9t-mainline-linux). It is an independent community port and remains a work in progress.

> **This is real hardware, not just a successful build log.** Arch-Davinci has booted on a physical Xiaomi Mi 9T, and KDE Plasma has started successfully.

## At a glance

| | |
|:--|:--|
| Device | Xiaomi Mi 9T (davinci) |
| Processor | Qualcomm Snapdragon 730 · SM7150 |
| Architecture | ARM64 / AArch64 |
| Operating system | Arch Linux ARM |
| Desktop environment | KDE Plasma |
| Display manager | SDDM |
| Kernel | 7.1.0-sm7150fix (prebuilt) |
| Boot chain | U-Boot · EFI System Partition |
| Root filesystem | ext4 |

## Hardware support

The essentials are already working on the device. The remaining work is about polishing the experience and validating the less-tested parts of the hardware.

### Working

- **Display and KDE Plasma** — the system boots to a graphical desktop.
- **Wi-Fi** — working.
- **Bluetooth** — working.
- **Audio** — working.
- **GPU acceleration** — working.
- **Charging** — working.

### Known issues and testing

- **Automatic screen rotation** — currently not working. Manual rotation is available through KDE display settings.
- **Root filesystem expansion** — a fix for the /dev/root device-name mismatch is included in the build; fresh-install behaviour still needs confirmation.
- **Camera, suspend/resume and long-term power behaviour** — not fully tested.

Hardware status is based on actual device testing and will be updated as more results become available.

## Get Arch-Davinci

Prebuilt images and release notes are published on GitHub.

<div align="center">

[![View releases](https://img.shields.io/badge/VIEW_RELEASES-18181b?style=for-the-badge&logo=github&logoColor=white)](https://github.com/flinchiks6/Arch-Davinci/releases)

</div>

Open the [Releases page](https://github.com/flinchiks6/Arch-Davinci/releases), choose the version you want to test, and read its release notes before using the files.

A packaged image set contains:

```text
Arch-Davinci/
├── uboot.img
├── esp.img
├── rootfs.img
└── SHA256SUMS
```

After extracting the archive, verify the checksums:

```bash
sha256sum -c SHA256SUMS
```

Every listed file should report OK.

> [!WARNING]
> **Experimental software.** Installing an operating system can erase data and may leave your phone unable to boot. Back up anything important first. Do not use flashing commands or partition layouts copied from another ROM or from Ubuntu-Davinci. Only follow installation instructions confirmed for the exact Arch-Davinci release and your device variant. If a verified procedure is not provided with the release, wait rather than guessing.

## Building the image

The project uses GitHub Actions to assemble the bootloader, EFI partition and Arch Linux ARM root filesystem, then validate and package the result.

[Open the build workflow →](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml)

The kernel is provided as a pinned prebuilt archive, so it does not need to be rebuilt for every image release.

### Build inputs

The workflow downloads its pinned inputs from [build-inputs-1](https://github.com/flinchiks6/Arch-Davinci/releases/tag/build-inputs-1):

- kernel-fix.tar.1.gz — kernel, modules and device-tree files.
- Arch-Davinci-source-bundle.tar.gz — Arch package definitions and device-specific rootfs overlay.

The workflow requires the repository secret ARCH_IMAGE_PASSWORD to configure the local mi9t account. Keep credentials in GitHub Secrets; never commit them to the repository.

## Device variants

The build inputs include two device-tree variants:

- davinci-fix.dtb — default variant.
- davinci-fix-visionox.dtb — for devices with a Visionox display panel.

The correct choice depends on the panel fitted to the phone. Check your device variant before building; do not select a DTB at random.

## What's next

The project is moving from “it boots” toward a more complete mobile Linux experience.

- [x] Build an Arch Linux ARM image for davinci.
- [x] Boot on a physical Xiaomi Mi 9T.
- [x] Start KDE Plasma.
- [x] Bring up Wi-Fi, Bluetooth, audio and GPU acceleration.
- [x] Confirm charging support.
- [x] Correct the U-Boot / FAT sector-size mismatch.
- [ ] Fix automatic screen rotation.
- [ ] Confirm automatic root filesystem expansion on a clean install.
- [ ] Test camera, suspend/resume and battery behaviour over longer sessions.
- [ ] Document and validate a repeatable installation procedure.

## Reporting a problem

Found something broken, or got another part of the phone working? Contributions from real-device testing are especially valuable.

When opening an issue, please include:

1. Your exact device and display variant, if known.
2. Arch-Davinci release and DTB variant.
3. What you were trying to do.
4. What happened and what you expected instead.
5. Steps to reproduce the issue.
6. Relevant logs or photos, with personal information removed.

[Create an issue →](https://github.com/flinchiks6/Arch-Davinci/issues)

## Credits

Arch-Davinci would not exist without the projects it builds upon:

- [mi9t-mainline-linux](https://github.com/SheroAbi/mi9t-mainline-linux) — device support and image-building foundation.
- [Arch Linux ARM](https://archlinuxarm.org/) — the ARM distribution.
- [KDE Plasma](https://kde.org/plasma-desktop/) — the desktop environment.
- [U-Boot](https://www.denx.de/wiki/U-Boot) — the bootloader.

---

<div align="center">

**Made for davinci. Built with Linux.**

<sub>Arch-Davinci is an independent community project and is not affiliated with Xiaomi, Arch Linux, KDE or the upstream mainline project.</sub>

</div>
