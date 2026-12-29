#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SCRIPT_DIR/common.sh"

export DEBIAN_FRONTEND=noninteractive LC_ALL=C
chroot "$ROOTFS2" apt-get update -qq
chroot "$ROOTFS2" apt-get install -y -qq --no-install-recommends \
  openssh-server sudo systemd-timesyncd ca-certificates locales iproute2 iputils-ping \
  ethtool iw wpasupplicant network-manager dnsmasq nftables \
  firmware-brcm80211 firmware-realtek wireless-regdb \
  vim-tiny less curl tmux usbutils pciutils parted gdisk dosfstools e2fsprogs kmod file zstd xz-utils rsync cron
echo ROOTFS_APT_OK
