# Arch-Davinci

<p align="center">
  <strong>Arch Linux ARM64 · KDE Plasma · Xiaomi Mi 9T</strong><br>
  <sub>An experimental community port for the Xiaomi Mi 9T (davinci), built on the Mi 9T mainline Linux work.</sub>
</p>

<p align="center">
  <a href="https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml"><img src="https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml/badge.svg?branch=mainline-arch" alt="Build status"></a>
  <a href="https://github.com/flinchiks6/Arch-Davinci/releases/tag/arch-davinci-0.1.0"><img src="https://img.shields.io/badge/release-0.1.0-blue" alt="Release 0.1.0"></a>
  <img src="https://img.shields.io/badge/architecture-AArch64-informational" alt="AArch64">
  <img src="https://img.shields.io/badge/device-Xiaomi%20Mi%209T-lightgrey" alt="Xiaomi Mi 9T">
  <img src="https://img.shields.io/badge/status-experimental-orange" alt="Experimental">
</p>

<p align="center">
  <a href="#download">Download</a> ·
  <a href="#project-status">Project status</a> ·
  <a href="#build">Build</a> ·
  <a href="#technical-overview">Technical overview</a> ·
  <a href="#safety-and-limitations">Limitations</a>
</p>

---

## About

**Arch-Davinci** is an experimental ARM64 Linux port for the **Xiaomi Mi 9T (codename: davinci)**. It combines Arch Linux ARM userspace with a KDE Plasma desktop and the device support provided by the [Mi 9T mainline project](https://github.com/SheroAbi/mi9t-mainline-linux).

The goal is to explore a desktop-class Linux experience on the Mi 9T—not to provide another Android ROM. The project is under active development; hardware support and first-boot behaviour still need validation on the actual device.

> [!WARNING]
> **Experimental testing release.** The project maintainer has confirmed that Arch-Davinci boots on a physical Xiaomi Mi 9T and starts KDE Plasma. This is not a stable or daily-driver release: automatic screen rotation is not working, and several hardware features remain unverified. A successful CI build does not prove that every device variant behaves identically. Back up important data and read the limitations before proceeding.

## Project status

| Component | Current state |
|---|---|
| Arch Linux ARM | Image built in GitHub Actions |
| Architecture | AArch64 |
| Desktop | KDE Plasma |
| Display manager | SDDM |
| Boot image / U-Boot | Build and image checks passed |
| ESP and root filesystem | Build and structural checks passed |
| Physical-device boot | Confirmed by project maintainer on Xiaomi Mi 9T |
| KDE Plasma desktop | Confirmed to start on the physical device |
| Automatic screen rotation | Not working / not yet fixed |
| Root filesystem auto-expansion | Fix included in the next build; previous image required manual `resize2fs` |
| Other hardware compatibility | Not fully tested |
| Installer integration | ZIP is published; automated flashing remains disabled pending further validation |

## Download

The current packaged build is available from **GitHub Releases**:

<p align="center">
  <a href="https://github.com/flinchiks6/Arch-Davinci/releases/tag/arch-davinci-0.1.0">
    <img src="https://img.shields.io/badge/Download-Arch--Davinci%200.1.0-2f81f7?style=for-the-badge&logo=github&logoColor=white" alt="Download Arch-Davinci 0.1.0">
  </a>
</p>

**Release:** [Arch-Davinci 0.1.0](https://github.com/flinchiks6/Arch-Davinci/releases/tag/arch-davinci-0.1.0)

The release contains:

- `Arch-Davinci-0.1.0.zip` — packaged image set.
- `SHA256SUMS` — checksums generated for the image files.
- `uboot.img` — separately published bootloader image.

The ZIP contains the following files at its root:

```text
Arch-Davinci-0.1.0.zip
├── uboot.img
├── esp.img
├── rootfs.img
└── SHA256SUMS
```

Before using an archive, verify its integrity. On Linux, after extracting the ZIP, run:

```bash
sha256sum -c SHA256SUMS
```

Only continue if every listed file reports `OK`.

## Installation status

The release is intended for experienced testers. **A verified, device-safe flashing procedure for Arch-Davinci has not yet been published, and the DavinciHUB installer keeps Arch-Davinci flashing disabled.**

Do not assume that the partition mapping or flashing commands used by Ubuntu-Davinci are valid for this image. Do not run generic fastboot commands copied from another distribution. The correct procedure must be confirmed specifically for Arch-Davinci before installation.

## Build

Arch-Davinci is built using GitHub Actions.

1. Open the [Actions workflow](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml).
2. Select **Build Arch Linux ARM for Xiaomi Mi 9T**.
3. Choose **Run workflow**.
4. Enter the release tag containing the build inputs (currently `build-inputs-1`).
5. Select the device tree variant appropriate for the display hardware.
6. Start the workflow and inspect the complete run before using its output.

The repository requires an Actions secret named `ARCH_IMAGE_PASSWORD`. It is used to configure the image's `mi9t` account; the password is not stored in this README.

### Build inputs

The workflow downloads two files from the input release:

- `kernel-fix.tar.1.gz` — prebuilt kernel, modules and device-tree files.
- `Arch-Davinci-source-bundle.tar.gz` — Arch-specific package list, PKGBUILDs and rootfs overlay.

The input release is currently [`build-inputs-1`](https://github.com/flinchiks6/Arch-Davinci/releases/tag/build-inputs-1).

The kernel is supplied as a prebuilt archive. The image workflow does not rebuild it on every run.

### Output

The workflow builds and validates:

- U-Boot image;
- EFI System Partition image;
- Arch Linux ARM root filesystem;
- SHA-256 checksum manifest;
- a maximum-compression ZIP package for the GitHub Release.

The workflow checks the image files, validates the ZIP archive, extracts it again, and verifies the checksums before publishing the ZIP asset.

## Technical overview

| Layer | Implementation |
|---|---|
| Device | Xiaomi Mi 9T — `davinci` |
| SoC | Qualcomm Snapdragon 730 / SM7150 |
| Userspace | Arch Linux ARM |
| Architecture | AArch64 |
| Desktop environment | KDE Plasma |
| Display manager | SDDM |
| Kernel | Prebuilt `7.1.0-sm7150fix` archive |
| Bootloader build | U-Boot from the pinned mainline source tree |
| Image format | U-Boot image, ESP image and ext4 rootfs image |

### Mainline source

The build uses [`SheroAbi/mi9t-mainline-linux`](https://github.com/SheroAbi/mi9t-mainline-linux), pinned to:

```text
3c7f1c33cef24511f25cdcde338e4f7800cf60ea
```

The upstream device base, hardware package and shared image-building library are retained from that pinned source. Arch-specific package definitions and rootfs configuration are layered on top.

### Device tree variants

Two DTB variants are available in the build inputs:

- `davinci-fix.dtb` — default variant.
- `davinci-fix-visionox.dtb` — variant intended for Visionox display hardware.

The correct variant depends on the device's display hardware. Do not select one at random; confirm the panel variant first.

## Safety and limitations

The following areas are **not yet confirmed or are known limitations**:

- long-term boot stability and first-boot behaviour across device variants;
- automatic root filesystem expansion (the new build includes a fix for `/dev/root` device naming);
- automatic screen rotation (currently not working);
- touchscreen and display behaviour beyond the initial successful Plasma session;
- Wi-Fi and Bluetooth;
- audio;
- GPU acceleration;
- suspend, screen-off and resume;
- battery and power management;
- camera and other device-specific peripherals.

Until these tests are completed, the project should be treated as a development build rather than a daily-driver operating system.

## Contributing and reporting issues

Testing reports are useful, especially when they include reproducible information. When opening an issue, include:

1. Exact device model and relevant hardware details.
2. Release version and selected DTB variant.
3. What you expected to happen.
4. What actually happened.
5. Steps to reproduce the issue.
6. Relevant logs, photos or command output (remove personal information first).

Please keep reports specific and avoid posting passwords, private keys, account tokens or other secrets.

## Credits

- [SheroAbi/mi9t-mainline-linux](https://github.com/SheroAbi/mi9t-mainline-linux) — mainline device support and image-building foundation.
- [Arch Linux ARM](https://archlinuxarm.org/) — ARM userspace distribution.
- [KDE Plasma](https://kde.org/plasma-desktop/) — desktop environment.
- [U-Boot](https://www.denx.de/wiki/U-Boot) — bootloader.

---

<p align="center">
  <sub>Arch-Davinci is an independent community project and is not affiliated with or endorsed by Xiaomi, Arch Linux, KDE or the upstream mainline project.</sub>
</p>
