<div align="center">

# Arch-Davinci

**Linux desktop built for Xiaomi Mi 9T**

[![Build](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml/badge.svg?branch=mainline-arch)](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml)
![Architecture](https://img.shields.io/badge/architecture-aarch64-111111?style=flat-square)
![Device](https://img.shields.io/badge/device-davinci-111111?style=flat-square)
![Kernel](https://img.shields.io/badge/kernel-7.1-111111?style=flat-square)
![Status](https://img.shields.io/badge/status-experimental-f0b44d?style=flat-square&labelColor=111111)

[Releases](https://github.com/flinchiks6/Arch-Davinci/releases) · [Build workflow](https://github.com/flinchiks6/Arch-Davinci/actions/workflows/build-arch.yml) · [Issues](https://github.com/flinchiks6/Arch-Davinci/issues)

</div>

> [!WARNING]
> **Experimental software. Not for daily use.** Installation can erase data or leave the device unable to boot. Back up your data and make sure you have a working recovery path before you try anything in this project.

---

## About

Arch-Davinci is an experimental **Arch Linux ARM** port for the **Xiaomi Mi 9T** (codename `davinci`, Qualcomm Snapdragon 730 / SM7150). It runs a KDE Plasma desktop directly on the phone.

It is not an Android ROM, a mock-up, or a remote desktop. The system boots through U-Boot and systemd-boot and runs a regular Arch Linux ARM userspace on a Linux kernel built from the mainline tree.

The project exists because the Mi 9T already has mainline Linux groundwork, and that work is not packaged as a desktop system. Arch-Davinci combines that groundwork with Arch Linux ARM and KDE Plasma in a reproducible image build.

**The goal** is a full Linux system with a desktop interface on a smartphone: a standard package manager, a standard desktop session, and an image that anyone can rebuild from this repository.

---

## Features

- **Arch Linux ARM** userspace for AArch64, with the stock `pacman` package manager.
- **KDE Plasma** desktop. SDDM starts a Plasma Wayland session, and Plasma Keyboard is set up as the on-screen keyboard for touch input.
- **Mainline-based Linux kernel** `7.1.0-sm7150fix`, built from the [Mi 9T mainline work](https://github.com/SheroAbi/mi9t-mainline-linux) on Linux 7.1.
- **Device-specific boot chain:** U-Boot, then systemd-boot on an EFI System Partition, then the Mi 9T device tree (`sm7150-xiaomi-davinci.dtb`).
- **Device support packages:** Wi-Fi calibration service, Bluetooth, NetworkManager, ModemManager, and Qualcomm/Hexagon userspace services (`qrtr`, `pd-mapper`, `rmtfs`, `tqftpserv`) for the SM7150 platform.
- **Firmware:** Mi 9T device firmware from the [sm7150-mainline firmware package](https://github.com/sm7150-mainline/firmware-xiaomi-davinci) and the Adreno `a630_sqe.fw` GPU firmware, checked against a pinned SHA-256.
- **First-boot root filesystem expansion** (`grow-rootfs`). Its validation on a fresh image is still pending, see [Roadmap](#roadmap).
- **No SSH server.** The image deliberately ships without `sshd` and without shared host keys.

---

## Hardware compatibility

Status as reported by the maintainer. The repository does not contain detailed test logs, so the scope of each test is not documented here.

| Component | Status |
|:--|:--|
| Display / KDE Plasma | Working |
| Wi-Fi | Working |
| Bluetooth | Working |
| Audio | Working |
| GPU acceleration | Working |
| Charging | Working |
| Automatic screen rotation | Not working |
| Camera | Not tested |
| Suspend / resume | Needs further testing |

**Known limitations in 0.1.0**

- Automatic screen rotation does not work. The sensor path (Qualcomm DSP, sensor services, `iio-sensor-proxy`, desktop session) still needs end-to-end validation on the phone.
- Chromium is not bundled in the 0.1.0 image.
- The ZIP package is close to GitHub's 2 GiB limit for a single release asset, so the image cannot grow much larger without changes to how it is distributed.

If you test a component, please report the release, the DTB variant and the result in an issue. This table is updated from real device reports.

---

## Installation

> [!IMPORTANT]
> **There is no verified flashing procedure yet.** This repository does not contain a flashing script, and the build script only builds images. It never writes to a device. The release workflow also notes that flashing through DavinciHUB is disabled until its installer is validated. Do not flash the images based on instructions from other ROMs or guides. A procedure will be added here only after it has been verified for a specific release and device variant.

### Requirements

- Xiaomi Mi 9T (`davinci`). Other devices are not supported.
- A backup of your data. Installation can erase the device.
- Free disk space for the ~1.9 GB download and the extracted images.
- Familiarity with recovering the device with the tools you plan to use.

### 1. Download

Open the [latest release](https://github.com/flinchiks6/Arch-Davinci/releases/tag/arch-davinci-0.1.0) and download:

- `Arch-Davinci-0.1.0.zip`: the image set (`uboot.img`, `esp.img`, `rootfs.img`, `SHA256SUMS`)
- `uboot.img` and `SHA256SUMS`, if you want them separately

Read the release notes before you use any image. They state the DTB variant and the known limitations of the build.

### 2. Verify the checksums

```bash
unzip Arch-Davinci-0.1.0.zip -d Arch-Davinci-0.1.0
cd Arch-Davinci-0.1.0
sha256sum -c SHA256SUMS
```

Continue only if every listed file reports `OK`.

### 3. Choose the DTB variant

The device tree is selected when the image is built. There are two variants:

| File | Use |
|:--|:--|
| `davinci-fix.dtb` | Default variant |
| `davinci-fix-visionox.dtb` | For devices with a Visionox display panel |

The correct variant depends on the panel fitted to your phone. Do not select one at random. If the release notes do not say which variant was used for the image you downloaded, ask in an issue before you continue.

---

## Building

The images are built by the GitHub Actions workflow in [`.github/workflows/build-arch.yml`](.github/workflows/build-arch.yml), or by the same steps run locally.

### Build pipeline

1. **Pinned inputs.** The workflow downloads two files from the [`build-inputs-1`](https://github.com/flinchiks6/Arch-Davinci/releases/tag/build-inputs-1) release and checks each one against a pinned SHA-256:
   - `kernel-fix.tar.1.gz`: prebuilt kernel `7.1.0-sm7150fix`, modules and device trees.
   - `Arch-Davinci-source-bundle.tar.gz`: Arch package definitions (`arch/PKGBUILDs`), package list and rootfs overlay.
2. **Source tree.** It checks out the [Mi 9T mainline sources](https://github.com/SheroAbi/mi9t-mainline-linux) at a pinned commit, then adds the Arch overlay and the two scripts from this repository.
3. **U-Boot.** [`image/build-uboot.sh`](image/build-uboot.sh) builds U-Boot from a pinned [Gelbpunkt/u-boot](https://github.com/Gelbpunkt/u-boot) commit and packs it as an Android boot image with [mkbootimg](https://github.com/osm0sis/mkbootimg).
4. **Images.** [`image/build-arch-image.sh`](image/build-arch-image.sh) downloads the Arch Linux ARM AArch64 rootfs, installs the Plasma and device packages in a chroot, builds the Mi 9T packages in an emulated ARM64 chroot, and creates `uboot.img`, `esp.img`, `rootfs.img` and `SHA256SUMS`.
5. **Verification.** The workflow checks the checksums, the Android boot image header, the ESP layout, the ext4 filesystem and the presence of the expected kernel, services and firmware in the rootfs.
6. **Packaging.** The images are packed into `Arch-Davinci-0.1.0.zip` with maximum compression. The ZIP is extracted and its checksums are checked again before it is published to the `arch-davinci-0.1.0` release.

### Requirements

The workflow runs on `ubuntu-24.04` and installs the following packages:

- Toolchain: `build-essential`, `gcc-aarch64-linux-gnu`, `make`, `bc`, `bison`, `flex`, `swig`, `pkg-config`
- Libraries and Python: `libssl-dev`, `libgnutls28-dev`, `libelf-dev`, `python3-pyelftools`, `python3-setuptools`
- Emulation: `qemu-user-static`, `binfmt-support`, for non-AArch64 hosts
- Image tools: `e2fsprogs`, `dosfstools`, `mtools`, `android-sdk-libsparse-utils`, `zstd`, `libarchive-tools`

The image scripts must run as root. They expect the assembled source layout described above, not just this repository.

### Build configuration

The workflow reads these settings from its environment. None of them is a secret, except the password.

| Variable | Default in workflow |
|:--|:--|
| `IMAGE_USER` | `mi9t` |
| `IMAGE_HOSTNAME` | `mi9t-arch` |
| `IMAGE_TIMEZONE` | `Europe/Tallinn` |
| `IMAGE_LOCALE` | `en_US.UTF-8` |
| `IMAGE_KEYMAP` | `us` |

The password of the image user comes from the repository secret `ARCH_IMAGE_PASSWORD`. Never put passwords, tokens or private keys in the repository, in workflow logs, in issues or in this README.

### GitHub Actions

- **Triggers:** a push to the `mainline-arch` branch, or a manual run (`workflow_dispatch`) with two inputs: `release_tag` (the release that holds the build inputs, default `build-inputs-1`) and `dtb` (`davinci-fix.dtb` or `davinci-fix-visionox.dtb`).
- **Runner:** `ubuntu-24.04`, with a 330-minute job timeout.
- **Concurrency:** builds run one at a time (`arch-davinci-build` group), and running builds are not cancelled.
- **Output:** the verified ZIP is uploaded to the `arch-davinci-0.1.0` release. The ZIP stays under GitHub's 2 GiB single-asset limit, or the workflow fails.

---

## Project structure

```text
Arch-Davinci/
├── .github/
│   └── workflows/
│       └── build-arch.yml        CI workflow: pinned inputs, image build, verification, release
├── image/
│   ├── build-arch-image.sh       Builds the rootfs, ESP and ext4 images and the checksums
│   └── build-uboot.sh            Builds U-Boot and packs it as an Android boot image
└── README.md
```

The repository holds the build orchestration and documentation. The following parts are not stored here. The workflow fetches or assembles them at build time:

- `arch/`: package list, `PKGBUILD`s and the rootfs overlay. It comes from the `Arch-Davinci-source-bundle.tar.gz` release asset.
- `device/` and `hardware-package/`: Mi 9T device files and hardware payload, from the pinned mainline source tree.
- `image/common/lib.sh`: shared image helpers from the mainline source tree.
- The kernel package `kernel-fix.tar.gz`, from the `build-inputs-1` release.

---

## Roadmap

- [ ] Fix automatic screen rotation.
- [ ] Validate first-boot root filesystem expansion on a fresh image.
- [ ] Improve stability across boot, Plasma sessions and connectivity.
- [ ] Test power consumption and suspend / resume.
- [ ] Check the camera.
- [ ] Improve the desktop experience.
- [ ] Publish a repeatable, device-safe installation procedure once it is verified.
- [ ] Expand the hardware compatibility report from device reports.

---

## Bug reports

Useful reports are specific, reproducible and tied to an exact build. Before you open an issue, check the [existing issues](https://github.com/flinchiks6/Arch-Davinci/issues) and the [release notes](https://github.com/flinchiks6/Arch-Davinci/releases).

Use this template:

~~~markdown
**Device model**
Xiaomi Mi 9T (davinci). Display panel variant, if known:

**Build**
Release or workflow run (for example `arch-davinci-0.1.0`), and the DTB variant used:

**Problem**
What happens.

**Expected behaviour**
What should happen.

**Steps to reproduce**
1.
2.
3.

**Logs and screenshots**
Attach `journalctl -b` output or `dmesg` output, or screenshots. Remove personal information first.
~~~

Do not attach passwords, private keys, access tokens or other secrets.

[**Open an issue →**](https://github.com/flinchiks6/Arch-Davinci/issues/new)

---

## Credits

Arch-Davinci is built on the work of others. The projects below are the origin of the code, packages and firmware used here.

- **[SheroAbi / mi9t-mainline-linux](https://github.com/SheroAbi/mi9t-mainline-linux)**: mainline device support for the Mi 9T (SM7150) and the basis of the kernel and image build.
- **[sm7150-mainline / firmware-xiaomi-davinci](https://github.com/sm7150-mainline/firmware-xiaomi-davinci)**: Mi 9T firmware package.
- **[Arch Linux ARM](https://archlinuxarm.org/)**: AArch64 userspace and rootfs.
- **[Arch Linux](https://archlinux.org/)**: the packaging system and package base.
- **[KDE Plasma](https://kde.org/plasma-desktop/)**: desktop environment.
- **[U-Boot](https://docs.u-boot-project.org/en/latest/)**: bootloader. The build uses the [Gelbpunkt/u-boot](https://github.com/Gelbpunkt/u-boot) fork.
- **[mkbootimg](https://github.com/osm0sis/mkbootimg)** by osm0sis: Android boot image packaging for U-Boot.
- **Community packages** built from `arch/PKGBUILDs` for the SM7150 platform: `qrtr`, `qmic`, `rmtfs`, `tqftpserv`, `pd-mapper`.
- **linux-firmware**: source of the `a630_sqe.fw` GPU firmware.

---

<div align="center">

Arch-Davinci is an independent community project. It is not affiliated with or endorsed by Xiaomi, Arch Linux, KDE or the upstream U-Boot and mainline Linux projects.

</div>
