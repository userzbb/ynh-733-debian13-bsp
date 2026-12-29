#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SCRIPT_DIR/common.sh"

cd "$BUILD_DIR"
R="$ROOTFS3"

for m in proc sys dev/pts dev run; do
    umount "$R/$m" 2>/dev/null || true
done
mkdir -p "$R/proc" "$R/sys" "$R/dev" "$R/run"
mount -t proc proc "$R/proc"
mount -t sysfs sysfs "$R/sys"
mount --bind /dev "$R/dev"
mount --bind /run "$R/run"
cp /etc/resolv.conf "$R/etc/resolv.conf"

cat > "$R/root/r3-apt.sh" <<'EOF'
#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update > /root/r3-apt.log 2>&1
apt-get install -y --no-install-recommends firmware-misc-nonfree i2c-tools bluez alsa-utils mesa-utils libgl1-mesa-dri libegl1 libgles2 mesa-vulkan-drivers wayland-utils >> /root/r3-apt.log 2>&1
apt-get clean >> /root/r3-apt.log 2>&1
EOF
chmod +x "$R/root/r3-apt.sh"
chroot "$R" /root/r3-apt.sh || true
echo APT_DONE

cd "$VENDOR612_DIR"
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
make INSTALL_MOD_PATH="$R" INSTALL_MOD_STRIP=1 modules_install > "$BUILD_DIR/r3-modinst.log" 2>&1
echo MOD_DONE

cd "$BUILD_DIR"
for m in proc sys dev run; do
    umount "$R/$m" 2>/dev/null || true
done
du -sh "$R"
ls "$R/lib/firmware/arm/mali/arch10.8/" 2>/dev/null | head
tail -3 "$R/root/r3-apt.log"
