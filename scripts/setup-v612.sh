#!/bin/bash
set -e
cd /home/miku/ai733-build
for m in proc sys dev/pts dev run; do umount rootfs3/$m 2>/dev/null || true; done
mkdir -p rootfs3/proc rootfs3/sys rootfs3/dev rootfs3/run
mount -t proc proc rootfs3/proc
mount -t sysfs sysfs rootfs3/sys
mount --bind /dev rootfs3/dev
mount --bind /run rootfs3/run
cp /etc/resolv.conf rootfs3/etc/resolv.conf
cat > rootfs3/root/r3-apt.sh <<'EOF'
#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update > /root/r3-apt.log 2>&1
apt-get install -y --no-install-recommends firmware-misc-nonfree i2c-tools bluez alsa-utils mesa-utils libgl1-mesa-dri libegl1 libgles2 mesa-vulkan-drivers wayland-utils >> /root/r3-apt.log 2>&1
apt-get clean >> /root/r3-apt.log 2>&1
EOF
chmod +x rootfs3/root/r3-apt.sh
chroot rootfs3 /root/r3-apt.sh || true
echo APT_DONE
cd /home/miku/ai733-build/vendor-6.12
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
make INSTALL_MOD_PATH=/home/miku/ai733-build/rootfs3 INSTALL_MOD_STRIP=1 modules_install > /home/miku/ai733-build/r3-modinst.log 2>&1
echo MOD_DONE
cd /home/miku/ai733-build
for m in proc sys dev run; do umount rootfs3/$m 2>/dev/null || true; done
du -sh rootfs3
ls rootfs3/lib/firmware/arm/mali/arch10.8/ 2>/dev/null | head
tail -3 rootfs3/root/r3-apt.log