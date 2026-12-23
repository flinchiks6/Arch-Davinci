#!/usr/bin/env bash
# Build an experimental Arch Linux ARM + Plasma image for Xiaomi Mi 9T (davinci).
#
# Prerequisite: scripts/build/build-kernel.sh must have produced kernel-fix.tar.gz.
# Output: dist/arch-image/{uboot,esp,rootfs}.img and SHA256SUMS.
# This script builds only; it never flashes a phone.
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
. "$REPO/image/common/lib.sh"

CALLER_HOME=$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)
IMAGE_USER=${IMAGE_USER:-mi9t}
IMAGE_HOSTNAME=${IMAGE_HOSTNAME:-mi9t-arch}
IMAGE_TIMEZONE=${IMAGE_TIMEZONE:-Europe/Tallinn}
IMAGE_LOCALE=${IMAGE_LOCALE:-en_US.UTF-8}
IMAGE_KEYMAP=${IMAGE_KEYMAP:-us}
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
export CROSS_COMPILE
KERNEL_TGZ=${KERNEL_TGZ:-$CALLER_HOME/mi9t-build/kernel-fix.tar.gz}
DTB=${DTB:-$REPO/kernel/devicetree/davinci-fix.dtb}
WORK=${WORK:-/var/tmp/mi9t-arch-image}
OUT=${OUT:-$REPO/dist/arch-image}
ARCH_ROOTFS_TARBALL=${ARCH_ROOTFS_TARBALL:-$WORK/ArchLinuxARM-aarch64-latest.tar.gz}
ARCH_ROOTFS_URL=${ARCH_ROOTFS_URL:-https://ca.us.mirror.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz}
KREL=7.1.0-sm7150fix

FIRMWARE_REPO=https://github.com/sm7150-mainline/firmware-xiaomi-davinci
FIRMWARE_COMMIT=7c25d3fe5883f25f8f068e89c6442b4c608835f0
A630_SQE_URL='https://kernel.googlesource.com/pub/scm/linux/kernel/git/firmware/linux-firmware/+/refs/heads/main/qcom/a630_sqe.fw?format=TEXT'
A630_SQE_SHA256=1c21b527d9183487cc550dabbb3f43e555df5a977a461934fc61f0635a9aa90c

R=$WORK/rootfs
K=$WORK/kernel
_mounts=()

require_arch_host() {
  [ "$(id -u)" = 0 ] || die "run as root (e.g. sudo image/build-arch-image.sh)"
  local t
  for t in git curl base64 bsdtar tar python3 openssl sha256sum \
           mkfs.vfat mcopy mmd mdir fsck.fat mke2fs e2fsck systemctl findmnt \
           gcc make gzip bison flex bc swig pkg-config chroot mount umount runuser \
           "${CROSS_COMPILE}gcc"; do
    command -v "$t" >/dev/null || die "missing host tool: $t"
  done
  python3 -c 'import elftools, setuptools' >/dev/null 2>&1 || \
    die "install the host Python packages pyelftools and setuptools"
  pkg-config --exists gnutls openssl || \
    die "install host development libraries for GnuTLS and OpenSSL"
  if [ "$(uname -m)" != aarch64 ]; then
    [ -x /usr/bin/qemu-aarch64-static ] || die "install qemu-user-static on the Linux build host"
    [ -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ] || die "qemu-aarch64 binfmt is not registered; enable qemu-user-static/binfmt on the host"
  fi
  [ -f "$KERNEL_TGZ" ] || die "no kernel package at $KERNEL_TGZ; run scripts/build/build-kernel.sh first or set KERNEL_TGZ"
  [ -f "$DTB" ] || die "Samsung DTB not found at $DTB"
  [ -f "$REPO/arch/packages.txt" ] || die "missing Arch package list"
  [ -d "$REPO/arch/PKGBUILDs" ] || die "missing Arch device PKGBUILDs"
  [ -d "$REPO/arch/rootfs" ] || die "missing Arch rootfs overlay"
  [ -d "$REPO/device/base" ] || die "missing mainline device base"
  [ -d "$REPO/hardware-package/usr" ] || die "missing mainline hardware payload"
  [ -f "$REPO/image/common/lib.sh" ] || die "missing original mainline image helpers"
}

arch_chroot() {
  local root=$1
  shift
  chroot "$root" /usr/bin/env -i \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/bin:/usr/sbin:/sbin:/bin \
    HOME=/root LC_ALL=C "$@"
}

fetch_commit() { # <repo> <commit> <dir>
  rm -rf "$3"
  git init -q "$3"
  git -C "$3" fetch -q --depth 1 "$1" "$2"
  git -C "$3" checkout -q FETCH_HEAD
}

cleanup_mounts() {
  local m
  for m in "${_mounts[@]}"; do umount -l "$m" 2>/dev/null || true; done
  _mounts=()
}

mount_chroot() {
  local root=$1 m
  for m in proc sys dev dev/pts run; do
    mkdir -p "$root/$m"
  done

  _mounts=()

  # Pacman determines available space by resolving CacheDir against
  # /proc/self/mountinfo. Give the cache directory an explicit bind mount:
  # this avoids failures when the rootfs is just a directory on the host
  # filesystem (including Btrfs subvolumes).
  mkdir -p "$root/var/cache/pacman/pkg"
  mount --bind "$root" "$root"
  _mounts=("$root" "${_mounts[@]}")

  mount --bind "$root/var/cache/pacman/pkg" "$root/var/cache/pacman/pkg"
  _mounts=("$root/var/cache/pacman/pkg" "${_mounts[@]}")

  mount -t proc proc "$root/proc"
  _mounts=("$root/proc" "${_mounts[@]}")

  mount -t sysfs sysfs "$root/sys"
  _mounts=("$root/sys" "${_mounts[@]}")

  mount --bind /dev "$root/dev"
  _mounts=("$root/dev" "${_mounts[@]}")

  mount -t devpts devpts "$root/dev/pts"
  _mounts=("$root/dev/pts" "${_mounts[@]}")

  mount -t tmpfs tmpfs "$root/run"
  _mounts=("$root/run" "${_mounts[@]}")
}

# copy_tree, make_ext4, sparse_image and checksums are reused from the original mainline image/common/lib.sh.

build_local_pkg() { # <pkgname>
  local name=$1 src="$R/home/alarm/build/$1" pkgfile
  [ -d "$REPO/arch/PKGBUILDs/$name" ] || die "missing PKGBUILD directory: $name"
  rm -rf "$src"
  mkdir -p "$src"
  copy_tree "$REPO/arch/PKGBUILDs/$name" "$src"
  arch_chroot "$R" chown -R alarm /home/alarm/build
  log "build $name (ARM64 in qemu chroot)"
  arch_chroot "$R" runuser -u alarm -- /bin/bash -lc \
    "cd /home/alarm/build/$name && makepkg --noconfirm --cleanbuild"
  pkgfile=$(find "$src" -maxdepth 1 -type f \
    \( -name '*.pkg.tar.zst' -o -name '*.pkg.tar.xz' -o -name '*.pkg.tar' \) \
    -printf '%f\n' | sort | tail -n1)
  [ -n "$pkgfile" ] || die "makepkg did not produce a package for $name"
  arch_chroot "$R" pacman --config /etc/pacman.conf.build -U --noconfirm \
    "/home/alarm/build/$name/$pkgfile"
}

log "check build environment"
require_arch_host
[ -z "${SSH_PUBKEY:-}" ] || die "SSH_PUBKEY is unsupported: this Arch target intentionally has no SSH server"
image_settings "$IMAGE_HOSTNAME"
mkdir -p "$WORK" "$OUT"

if grep -q " $(realpath -m "$R")/" /proc/mounts; then
  die "something is still mounted under $R; unmount it before rebuilding"
fi
trap cleanup_mounts EXIT

log "kernel package"
rm -rf "$K"
mkdir -p "$K"
tar -xzf "$KERNEL_TGZ" -C "$K"
[ -f "$K/boot/vmlinuz-$KREL" ] && [ -d "$K/lib/modules/$KREL" ] || die "$KERNEL_TGZ is not a $KREL kernel package"
rm -f "$KERNEL_TGZ"
# Only the extracted kernel tree is needed for the remainder of this build.

log "Arch Linux ARM aarch64 rootfs"
if [ ! -f "$ARCH_ROOTFS_TARBALL" ]; then
  mkdir -p "$(dirname "$ARCH_ROOTFS_TARBALL")"
  partial="${ARCH_ROOTFS_TARBALL}.partial"
  rm -f "$partial"
  curl -fL --retry 3 "$ARCH_ROOTFS_URL" -o "$partial"
  mv "$partial" "$ARCH_ROOTFS_TARBALL"
fi
rm -rf --one-file-system "$R"
mkdir -p "$R"
bsdtar -xpf "$ARCH_ROOTFS_TARBALL" -C "$R"
rm -f "$ARCH_ROOTFS_TARBALL"
if [ "$(uname -m)" != aarch64 ]; then
  cp /usr/bin/qemu-aarch64-static "$R/usr/bin/"
fi

# Keep the rootfs' original resolv.conf target; use the host resolver only while
# packages and pinned source builds are being installed in the chroot.
RESOLV_TARGET=
if [ -L "$R/etc/resolv.conf" ]; then RESOLV_TARGET=$(readlink "$R/etc/resolv.conf"); fi
rm -f "$R/etc/resolv.conf"
cp /etc/resolv.conf "$R/etc/resolv.conf"

mount_chroot "$R"
log "initialize Arch keyring and install desktop/device dependencies"
arch_chroot "$R" pacman-key --init
arch_chroot "$R" pacman-key --populate archlinuxarm
# The generic AArch64 tarball ships its own kernel. Remove it before the
# desktop transaction; the Mi 9T kernel is supplied separately.
if arch_chroot "$R" pacman -Qq linux-aarch64 >/dev/null 2>&1; then
  arch_chroot "$R" pacman -Rdd --noconfirm linux-aarch64
fi
chmod 755 "$R/var/cache/pacman/pkg"
# Verify that both the host and the chroot see the dedicated cache mount.
log "pacman cache mount (host view)"
findmnt -T "$R/var/cache/pacman/pkg" || die "host cannot resolve the pacman cache mount"
log "pacman cache mount (chroot view)"
arch_chroot "$R" findmnt -T /var/cache/pacman/pkg || \
  die "chroot cannot resolve /var/cache/pacman/pkg mount"
arch_chroot "$R" df -hT /var/cache/pacman/pkg
# Disable sandbox features that may be unavailable to a chroot on some hosts.
if ! grep -q '^DisableSandboxFilesystem$' "$R/etc/pacman.conf"; then
  sed -i '/^\[options\]/a DisableSandboxFilesystem' "$R/etc/pacman.conf"
fi
if ! grep -q '^DisableSandboxSyscalls$' "$R/etc/pacman.conf"; then
  sed -i '/^\[options\]/a DisableSandboxSyscalls' "$R/etc/pacman.conf"
fi
mapfile -t PKGS < <(grep -vE '^[[:space:]]*(#|$)' "$REPO/arch/packages.txt" | awk '{print $1}' | grep -vx linux-firmware)
printf '%s\n' "${PKGS[@]}" | grep -qx base-devel || PKGS+=(base-devel)
log "disk space before pacman: $(df -h "$WORK" | tail -n1)"
arch_chroot "$R" pacman -Syu --noconfirm --needed "${PKGS[@]}"
rm -f "$R"/var/cache/pacman/pkg/*
log "disk space after pacman: $(df -h "$WORK" | tail -n1)"
rm -f "$R"/boot/* "$R"/boot/.[!.]* "$R"/boot/..?* 2>/dev/null || true

# makepkg must not run as root. The stock ALARM 'alarm' user is used only for
# the package builds and is removed before the final rootfs is sealed.
arch_chroot "$R" id alarm >/dev/null 2>&1 || \
  die "the selected Arch Linux ARM rootfs must provide the stock 'alarm' user"
mkdir -p "$R/home/alarm/build"
cp "$R/etc/pacman.conf" "$R/etc/pacman.conf.build"
if grep -qE '^[[:space:]]*LocalFileSigLevel[[:space:]]*=' "$R/etc/pacman.conf.build"; then
  sed -i -E 's/^[[:space:]]*LocalFileSigLevel[[:space:]]*=.*/LocalFileSigLevel = Optional/' "$R/etc/pacman.conf.build"
else
  sed -i '/^\[options\]/a LocalFileSigLevel = Optional' "$R/etc/pacman.conf.build"
fi
for pkg in qrtr qmic rmtfs tqftpserv pd-mapper; do build_local_pkg "$pkg"; done
rm -f "$R/etc/pacman.conf.build"
# Keep the target image free of the temporary compiler and makepkg toolchain.
arch_chroot "$R" pacman -Rns --noconfirm base-devel qmic gcc make fakeroot patch \
  meson ninja pkgconf git
arch_chroot "$R" pacman -Q file >/dev/null || die "file package was removed from the target rootfs"
[ -e "$R/usr/lib/libmagic.so.1" ] || die "libmagic.so.1 is missing from the target rootfs"

log "apply Arch-specific rootfs overlay"
copy_tree "$REPO/arch/rootfs" "$R"

log "device firmware and kernel modules"
fetch_commit "$FIRMWARE_REPO" "$FIRMWARE_COMMIT" "$WORK/firmware"
copy_tree "$WORK/firmware/usr" "$R/usr"
curl -fsSL "$A630_SQE_URL" | base64 -d > "$WORK/a630_sqe.fw"
echo "$A630_SQE_SHA256  $WORK/a630_sqe.fw" | sha256sum -c - >/dev/null || die "a630_sqe.fw checksum mismatch"
install -D -m 644 "$WORK/a630_sqe.fw" "$R/usr/lib/firmware/qcom/a630_sqe.fw"

rm -rf "$R/usr/lib/modules/$KREL"
mkdir -p "$R/usr/lib/modules"
cp -a "$K/lib/modules/$KREL" "$R/usr/lib/modules/"
chown -R 0:0 "$R/usr/lib/modules/$KREL"
arch_chroot "$R" depmod -a "$KREL"

log "Mi 9T device support"
copy_tree "$REPO/device/base" "$R"
copy_tree "$REPO/hardware-package/etc" "$R/etc"
copy_tree "$REPO/hardware-package/usr" "$R/usr"
printf '/usr/local/lib/aarch64-linux-gnu\n' > "$R/etc/ld.so.conf.d/mi9t-hardware.conf"
if ! arch_chroot "$R" getent group fastrpc >/dev/null 2>&1; then
  arch_chroot "$R" groupadd --system fastrpc
fi
if ! arch_chroot "$R" getent passwd fastrpc >/dev/null 2>&1; then
  arch_chroot "$R" useradd --system --no-create-home --gid fastrpc \
    --home-dir /nonexistent --shell /usr/bin/nologin fastrpc
fi
arch_chroot "$R" ldconfig

log "configure local Plasma login and system services"
if arch_chroot "$R" id alarm >/dev/null 2>&1; then
  arch_chroot "$R" userdel -r alarm
fi
for group in wheel video audio input storage network render; do
  arch_chroot "$R" groupadd --system --force "$group" 2>/dev/null || true
done
if arch_chroot "$R" id "$IMAGE_USER" >/dev/null 2>&1; then
  die "user $IMAGE_USER already exists in the rootfs; choose another IMAGE_USER"
fi
arch_chroot "$R" useradd -m -s /bin/bash -G wheel,video,audio,input,storage,network,render "$IMAGE_USER"
arch_chroot "$R" usermod -p "$IMAGE_PASSWORD_HASH" "$IMAGE_USER"
arch_chroot "$R" passwd -l root

mkdir -p "$R/etc/sudoers.d"
printf '%%wheel ALL=(ALL:ALL) ALL\n' > "$R/etc/sudoers.d/10-wheel"
chmod 440 "$R/etc/sudoers.d/10-wheel"
arch_chroot "$R" visudo -c -f /etc/sudoers >/dev/null

printf '%s UTF-8\n' "$IMAGE_LOCALE" >> "$R/etc/locale.gen"
arch_chroot "$R" locale-gen
printf 'LANG=%s\n' "$IMAGE_LOCALE" > "$R/etc/locale.conf"
[ -f "$R/usr/share/zoneinfo/$IMAGE_TIMEZONE" ] || \
  die "unknown target timezone: $IMAGE_TIMEZONE"
ln -sf "/usr/share/zoneinfo/$IMAGE_TIMEZONE" "$R/etc/localtime"
printf '%s\n' "$IMAGE_HOSTNAME" > "$R/etc/hostname"
mkdir -p "$R/etc/X11/xorg.conf.d"
cat > "$R/etc/X11/xorg.conf.d/00-keyboard.conf" <<EOF
Section "InputClass"
    Identifier "system-keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "$IMAGE_KEYMAP"
EndSection
EOF
cat > "$R/etc/hosts" <<EOF
127.0.0.1 localhost
127.0.1.1 $IMAGE_HOSTNAME
::1 localhost ip6-localhost ip6-loopback
EOF

SESSION_FILE=$(find "$R/usr/share/wayland-sessions" -maxdepth 1 -type f \
  \( -name 'plasma.desktop' -o -name 'plasmawayland.desktop' \) -printf '%f\n' | sort | head -n1)
[ -n "$SESSION_FILE" ] || die "Plasma Wayland session file not found after package installation"
SESSION=${SESSION_FILE%.desktop}
mkdir -p "$R/etc/sddm.conf.d"
cat > "$R/etc/sddm.conf.d/10-autologin.conf" <<EOF
[Autologin]
User=$IMAGE_USER
Session=$SESSION
Relogin=false
EOF
# Leave an on-screen keyboard available if autologin/session startup fails.
cat > "$R/etc/sddm.conf.d/20-virtual-keyboard.conf" <<'EOF'
[General]
InputMethod=qtvirtualkeyboard
EOF

# Plasma Keyboard is KWin's Wayland input method; it should appear when a
# text field is focused by touch. Apply this as the system-wide default.
[ -f "$R/usr/share/applications/org.kde.plasma.keyboard.desktop" ] || \
  die "plasma-keyboard desktop entry missing after package installation"
mkdir -p "$R/etc/xdg"
cat > "$R/etc/xdg/kwinrc" <<'EOF'
[Wayland]
InputMethod=/usr/share/applications/org.kde.plasma.keyboard.desktop
VirtualKeyboardEnabled=true
EOF

# Remove the generic image's SSH daemon and ensure no remote shell is enabled.
if arch_chroot "$R" pacman -Qq openssh >/dev/null 2>&1; then
  arch_chroot "$R" pacman -Rns --noconfirm openssh
fi
systemctl --root="$R" disable sshd.service sshd.socket 2>/dev/null || true
# The generic ALARM image enables systemd-networkd; use NetworkManager only.
systemctl --root="$R" disable systemd-networkd.service systemd-networkd.socket \
  systemd-networkd-wait-online.service 2>/dev/null || true

mkdir -p "$R/boot/efi"
cat > "$R/etc/fstab" <<'FSTAB'
# U-Boot + systemd-boot layout for Mi 9T (davinci)
/dev/sda32  /          ext4  defaults,noatime  0 1
/dev/sda30  /boot/efi  vfat  defaults,noatime,umask=0077,nofail  0 2
FSTAB

# Restore the image's normal resolver symlink after build-time package fetches.
rm -f "$R/etc/resolv.conf"
if [ -n "$RESOLV_TARGET" ]; then
  ln -s "$RESOLV_TARGET" "$R/etc/resolv.conf"
else
  ln -s ../run/systemd/resolve/stub-resolv.conf "$R/etc/resolv.conf"
fi

# Create no shared SSH host keys; SSH is deliberately absent from this image.
rm -f "$R"/etc/ssh/ssh_host_* 2>/dev/null || true
: > "$R/etc/machine-id"
rm -f "$R/var/lib/dbus/machine-id"
rm -rf "$R"/var/cache/pacman/pkg/* "$R"/tmp/* "$R"/var/tmp/* "$R/root/.bash_history"
rm -f "$R/usr/bin/qemu-aarch64-static"
arch_chroot "$R" chown -R "$IMAGE_USER" "/home/$IMAGE_USER"
cleanup_mounts

# Hexagon DSP and IIO units are started by the hardware package's udev
# SYSTEMD_WANTS rule; they intentionally have no [Install] section.
# Ensure all service and udev-triggered unit files exist before writing an image.
for unit in sddm.service NetworkManager.service bluetooth.service qrtr-ns.service \
            pd-mapper.service rmtfs.service tqftpserv.service \
            mi9t-wlan-calibration.service mi9t-hexagon-root.service \
            mi9t-hexagon-sensors.service; do
  if [ ! -e "$R/usr/lib/systemd/system/$unit" ] && \
     [ ! -e "$R/usr/local/lib/systemd/system/$unit" ] && \
     [ ! -e "$R/etc/systemd/system/$unit" ]; then
    die "required systemd unit missing: $unit"
  fi
done
systemctl --root="$R" enable sddm.service NetworkManager.service \
  systemd-resolved.service bluetooth.service ModemManager.service \
  serial-getty@ttyGS0.service grow-rootfs.service qrtr-ns.service \
  pd-mapper.service rmtfs.service tqftpserv.service \
  mi9t-wlan-calibration.service
systemctl --root="$R" set-default graphical.target

mkdir -p "$OUT"
rm -f "$OUT/uboot.img" "$OUT/esp.img" "$OUT/rootfs.img" "$OUT/SHA256SUMS"

log "EFI System Partition: systemd-boot, Mi 9T kernel and Samsung DTB"
ESP=$WORK/esp.img
rm -f "$ESP"
truncate -s 256M "$ESP"
mkfs.vfat -F 32 -S 4096 -n ESP "$ESP" >/dev/null

# Mi 9T exposes the ESP through U-Boot as a 4K-logical-sector device.
# Keep the FAT BPB sector size aligned with that device, and fail the build
# if the formatter silently produces a 512-byte-sector filesystem.
ESP_SECTOR_SIZE=$(python3 -c 'import struct,sys; f=open(sys.argv[1],"rb"); f.seek(11); print(struct.unpack("<H",f.read(2))[0])' "$ESP")
[ "$ESP_SECTOR_SIZE" = "4096" ] || die "ESP reports $ESP_SECTOR_SIZE-byte FAT sectors; expected 4096"
fsck.fat -n "$ESP" >/dev/null || die "ESP FAT filesystem validation failed"

export MTOOLS_SKIP_CHECK=1
mmd -i "$ESP" ::/EFI ::/EFI/BOOT ::/loader ::/loader/entries ::/dtbs ::/dtbs/qcom
SYSTEMD_BOOT="$R/usr/lib/systemd/boot/efi/systemd-bootaa64.efi"
[ -f "$SYSTEMD_BOOT" ] || die "systemd-boot AA64 EFI binary is missing from the Arch rootfs"
mcopy -i "$ESP" "$SYSTEMD_BOOT" ::/EFI/BOOT/BOOTAA64.EFI
mcopy -i "$ESP" "$K/boot/vmlinuz-$KREL" ::/vmlinuz-fix
mcopy -i "$ESP" "$DTB" ::/dtbs/qcom/sm7150-xiaomi-davinci.dtb
printf 'timeout 3\ndefault arch-plasma.conf\n' > "$WORK/loader.conf"
cat > "$WORK/arch-plasma.conf" <<'EOF'
title Arch Linux ARM - Plasma Desktop
sort-key aaa
linux /vmlinuz-fix
devicetree /dtbs/qcom/sm7150-xiaomi-davinci.dtb
options root=/dev/sda32 rw rootwait console=tty0 console=ttyGS0,115200 loglevel=4 arm_smmu.disable_bypass=0 quiet
EOF
mcopy -i "$ESP" "$WORK/loader.conf" ::/loader/loader.conf
mcopy -i "$ESP" "$WORK/arch-plasma.conf" ::/loader/entries/arch-plasma.conf
cp "$ESP" "$OUT/esp.img"

log "ext4 Arch root filesystem"
make_ext4 "$R" "$WORK/rootfs.raw" mi9t-arch-root
sparse_image "$WORK/rootfs.raw" "$OUT/rootfs.img"
rm -f "$WORK/rootfs.raw"

log "U-Boot"
WORK="$WORK/uboot" OUT="$OUT" "$REPO/image/build-uboot.sh"
checksums "$OUT"
log "done: build only; review dist/arch-image/SHA256SUMS before any flashing"