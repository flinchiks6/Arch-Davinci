<div align="center">

# DAVINCI / ARCH

### A desktop Linux experiment for Xiaomi Mi 9T

**ARCH LINUX ARM · KDE PLASMA · AARCH64**

<br/>

[![Build](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml/badge.svg?branch=mainline-arch)](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml)
![Platform](https://img.shields.io/badge/PLATFORM-ARM64-ffffff?style=flat-square&labelColor=111111)
![Device](https://img.shields.io/badge/DEVICE-DAVINCI-ffffff?style=flat-square&labelColor=111111)
![Status](https://img.shields.io/badge/STATUS-EXPERIMENTAL-f0b44d?style=flat-square&labelColor=111111)

<br/>

> **A pocket-sized machine. A full Linux desktop. No compromises in ambition.**

[ DOWNLOADS ](https://github.com/flinchiks6/Arch-Davinci/releases) ·
[ BUILD STATUS ](https://github.com/flinchiks6/Arch-Davinci/actions) ·
[ REPORT AN ISSUE ](https://github.com/flinchiks6/Arch-Davinci/issues)

</div>

---

## 00 / PROJECT

Arch-Davinci is an experimental **Arch Linux ARM port** for the **Xiaomi Mi 9T (davinci)**, bringing a KDE Plasma desktop to Qualcomm's Snapdragon 730 platform.

This is not an Android ROM, a mock-up, or a remote desktop. The project aims to run a desktop-class Linux userspace directly on the phone, using the ongoing [Mi 9T mainline Linux work](https://github.com/SheroAbi/mi9t-mainline-linux) as its hardware foundation.

The first successful boot on physical Mi 9T hardware has been confirmed, and KDE Plasma has reached the desktop.

<div align="center">

### STATUS: FIELD TESTING

**Boot confirmed · Plasma confirmed · Hardware validation ongoing**

</div>

> [!WARNING]
> **Experimental software — not for daily use.** Hardware support is incomplete, automatic screen rotation is currently not working, and some behaviour has not been validated. Installation can erase data or leave the device unable to boot. Keep a tested recovery path and a backup before experimenting.

---

## 01 / AT A GLANCE

| Item | Details |
|:--|:--|
| Target device | Xiaomi Mi 9T |
| Device codename | `davinci` |
| SoC | Qualcomm Snapdragon 730 / SM7150 |
| Architecture | ARM64 / AArch64 |
| Distribution | Arch Linux ARM |
| Desktop | KDE Plasma |
| Display manager | SDDM |
| Kernel | Prebuilt `7.1.0-sm7150fix` |
| Boot stack | U-Boot + EFI System Partition |
| Root filesystem | ext4 |
| Release channel | Experimental |

## 02 / DEVICE STATUS

A successful build is not the same as complete hardware support. This table reflects what has actually been confirmed so far.

| Component | Status |
|:--|:--|
| Boot on physical Mi 9T | **Confirmed** |
| KDE Plasma session | **Confirmed** |
| U-Boot / ESP image generation | **Build checks passed** |
| Root filesystem expansion | **Needs validation** |
| Automatic screen rotation | **Not working** |
| Wi-Fi / Bluetooth | Not fully validated for this build |
| Audio / GPU acceleration | Not fully validated for this build |
| Camera / suspend / power management | Not tested |

If you test a component, please share the exact release, DTB variant and result so this table can be updated from real device reports.

---

## 03 / DOWNLOAD

<div align="center">

### GET THE BUILD

Download packages and checksums from the GitHub Releases page.

[![Open Releases](https://img.shields.io/badge/OPEN_GITHUB_RELEASES-ffffff?style=for-the-badge&logo=github&logoColor=111111&labelColor=111111)](https://github.com/flinchiks6/Arch-Davinci/releases)

</div>

The current release page is the source of truth for available assets and version information. Read the release notes before using any image.

### Package layout

The image package is expected to contain:

```text
Arch-Davinci/
├── uboot.img       # Bootloader image
├── esp.img         # EFI System Partition
├── rootfs.img      # Arch Linux ARM root filesystem
└── SHA256SUMS      # Integrity checksums
```

Verify checksums after extracting the archive:

```bash
sha256sum -c SHA256SUMS
```

Continue only when every listed file reports `OK`.

> [!IMPORTANT]
> Do not assume that flashing instructions for Ubuntu-Davinci or another ROM are interchangeable with Arch-Davinci. Use only a procedure explicitly documented for the exact Arch-Davinci release and device variant. If the release does not provide verified installation instructions, do not improvise partition or fastboot commands.

---

## 04 / BUILD PIPELINE

Arch-Davinci is assembled through GitHub Actions. The kernel is supplied as a pinned prebuilt archive, so the image workflow does not rebuild it on every run.

[**Open the build workflow →**](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml)

### Build flow

```text
PINNED BUILD INPUTS
        │
        ▼
ARCH ROOTFS + DEVICE OVERLAY
        │
        ▼
UBOOT / ESP / ROOTFS IMAGES
        │
        ▼
IMAGE & CHECKSUM VALIDATION
        │
        ▼
RELEASE PACKAGE
```

### Required configuration

The workflow uses the following repository secret:

| Secret | Purpose |
|:--|:--|
| `ARCH_IMAGE_PASSWORD` | Configures the local `mi9t` account in the generated image |

Never put passwords, tokens or private keys in the repository, workflow logs or README.

### Build inputs

The workflow downloads its pinned build inputs from the project's input release:

- `kernel-fix.tar.1.gz` — prebuilt kernel, modules and device-tree files.
- `Arch-Davinci-source-bundle.tar.gz` — Arch package definitions and rootfs overlay.

See the [build-inputs-1 release](https://github.com/flinchiks6/Arch-Davinci/releases/tag/build-inputs-1) for the source bundle.

---

## 05 / HARDWARE NOTES

### Display variants

The build inputs include two device-tree variants:

- `davinci-fix.dtb` — default variant.
- `davinci-fix-visionox.dtb` — intended for Visionox display hardware.

The correct variant depends on the panel fitted to the device. Do not select one at random.

### Automatic rotation

Manual display rotation is available through KDE's display configuration tools, but automatic rotation is currently a known limitation. The sensor path involves the Qualcomm DSP, the sensor services, `iio-sensor-proxy` and the desktop session. It still needs end-to-end validation on the phone.

### Root filesystem

A previous installation exposed a mismatch between the root device name reported by the mount system and the underlying partition. The filesystem had to be expanded manually with `resize2fs`. First-boot automatic expansion must be verified on a fresh image before it is considered fixed.

---

## 06 / ROADMAP

- [x] Produce an Arch Linux ARM image for davinci.
- [x] Build a KDE Plasma desktop image.
- [x] Confirm a successful boot on physical Xiaomi Mi 9T hardware.
- [x] Correct the EFI FAT sector-size mismatch for the device's U-Boot.
- [ ] Validate first-boot root filesystem expansion.
- [ ] Diagnose and fix automatic screen rotation.
- [ ] Validate Wi-Fi, Bluetooth, audio and GPU acceleration.
- [ ] Test suspend, resume and battery behaviour.
- [ ] Validate a repeatable, device-safe installation procedure.
- [ ] Expand the hardware compatibility report.

---

## 07 / BUG REPORTS

Useful reports are specific, reproducible and tied to an exact build.

When opening an issue, include:

1. Exact device model and display panel variant, if known.
2. Arch-Davinci release version.
3. Selected DTB variant.
4. What you expected to happen.
5. What actually happened.
6. Steps to reproduce the issue.
7. Relevant logs or photos, with personal information removed.

Please do not attach passwords, private keys, access tokens or other secrets.

[**Open an issue →**](https://github.com/flinchiks6/Arch-Davinci/issues)

---

## 08 / CREDITS

- [SheroAbi / mi9t-mainline-linux](https://github.com/SheroAbi/mi9t-mainline-linux) — mainline device support and image-building foundation.
- [Arch Linux ARM](https://archlinuxarm.org/) — ARM userspace.
- [KDE Plasma](https://kde.org/plasma-desktop/) — desktop environment.
- [U-Boot](https://www.denx.de/wiki/U-Boot) — bootloader.

---

<div align="center">

### BUILT FOR DAVINCI. POWERED BY LINUX.

<sub>Arch-Davinci is an independent community project. It is not affiliated with or endorsed by Xiaomi, Arch Linux, KDE or the upstream mainline project.</sub>

<br/>

<sub>Project: <a href="https://github.com/flinchiks6/Arch-Davinci">flinchiks6 / Arch-Davinci</a></sub>

</div>
