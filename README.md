# Arch-Davinci

Experimental Arch Linux ARM64 + KDE Plasma image for Xiaomi Mi 9T (davinci).

This repository builds a phone image using the already-built `7.1.0-sm7150fix`
kernel. It does **not** rebuild the kernel and does **not** flash a device.

## One-time setup

1. Create a GitHub Release in this repository (for example tag `build-inputs-1`).
2. Attach these two files to that release:
   - `kernel-fix.tar.gz` — the prepared kernel archive.
   - `arch-source-bundle.tar.gz` — the source bundle generated from the
     matching `mi9t-mainline-linux` source snapshot.
3. In **Settings → Secrets and variables → Actions**, add a repository secret
   named `ARCH_IMAGE_PASSWORD`. This is the password for the `mi9t` account
   in the generated image. Do not put the password in the repository.
4. Open **Actions → Build Arch Linux ARM for Xiaomi Mi 9T → Run workflow**.
   Enter the release tag and select the correct DTB variant.

## Output

A successful run uploads these files to the same GitHub Release used as the input:

- `uboot.img`
- `esp.img`
- `rootfs.img`
- `SHA256SUMS`

The workflow checks the kernel archive, verifies the image checksums, checks the
Android boot-image header, and inspects the EFI partition. Images are published
as release assets rather than Actions artifacts, avoiding the Actions artifact
storage quota. A successful CI build
is not a guarantee that every phone revision boots; test carefully before
flashing.

## Device tree

- `davinci-fix.dtb` — default variant.
- `davinci-fix-visionox.dtb` — Visionox panel variant.

Choose the variant matching the phone display. Do not assume the default is
correct if the panel revision is unknown.

## Status

Experimental. The build workflow and image have to pass CI and then be tested
on the target device before this can be called a working Arch port.
