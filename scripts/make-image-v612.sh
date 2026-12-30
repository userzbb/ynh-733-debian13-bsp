#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$SCRIPT_DIR/common.sh"

cd "$BUILD_DIR"
R="$ROOTFS"
for m in "$R/proc" "$R/sys" "$R/dev/pts" "$R/dev" "$R/run"; do
    umount "$m" 2>/dev/null || true
done

GUID=$(cat /proc/sys/kernel/random/uuid)

# Install the AI733 MCU poweroff hook (validated user-space shutdown path).
AI733_HOOK="${AI733_HOOK:-$SCRIPT_DIR/../configs/ai733-mcu-poweroff.sh}"
if [ -f "$AI733_HOOK" ]; then
    install -D -m 0755 "$AI733_HOOK" "$R/usr/lib/systemd/system-shutdown/ai733-mcu-poweroff"
fi

echo "PARTUUID=$GUID" > "$BUILD_DIR/partuuid-v612.txt"
mkdir -p "$R/extlinux"
cat > "$R/etc/fstab" <<EOF
PARTUUID=$GUID  /  ext4  defaults,noatime  0 1
EOF
cat > "$R/extlinux/extlinux.conf" <<EOF
default debian
timeout 30
label debian
  menu label Debian 13 (trixie) / Rockchip vendor 6.12.69
  kernel /boot/Image
  fdt /boot/vendor-boot-fdt.dtb
  append root=PARTUUID=$GUID rootfstype=ext4 rootwait rw console=ttyS2,1500000n8 earlycon=uart8250,mmio32,0xfeb50000 cma=256M
EOF

CAP=8589934592
P1_START=65536
P1_END=$(( (33554432 + 234863616) / 512 - 1 ))
P2_START=524288
P2_END=$(( CAP / 512 - 34 ))
IMG="$BUILD_DIR/ai733-debian13-vendor6.12.69.img"
rm -f "$IMG"
truncate -s "$CAP" "$IMG"
sgdisk --clear --set-alignment=1 \
  --new=1:${P1_START}:${P1_END} --change-name=1:AI_733_REC --typecode=1:8300 \
  --new=2:${P2_START}:${P2_END} --change-name=2:AI_733_SYS --typecode=2:8300 \
  --partition-guid=2:$GUID "$IMG" >"$BUILD_DIR/sgdisk-v612.log" 2>&1

BS=4096
dd if="$PARTS_DIR/loader.bin" of="$IMG" bs=$BS seek=$((32768/BS)) conv=notrunc status=none
dd if="$PARTS_DIR/env0.bin" of="$IMG" bs=$BS seek=$((16777216/BS)) conv=notrunc status=none
dd if="$PARTS_DIR/env1.bin" of="$IMG" bs=$BS seek=$((16908288/BS)) conv=notrunc status=none
dd if="$PARTS_DIR/recovery.ext4" of="$IMG" bs=$BS seek=$((33554432/BS)) conv=notrunc status=none

P2_BYTES=$(( (P2_END - P2_START + 1) * 512 ))
RF="$BUILD_DIR/rootfs-6.12.69.ext4"
rm -f "$RF"
truncate -s "$P2_BYTES" "$RF"
mkfs.ext4 -q -F -L AI_733_SYS -U "$(cat /proc/sys/kernel/random/uuid)" -d "$R" "$RF"
e2fsck -fn "$RF" >"$BUILD_DIR/e2fsck-v612.log" 2>&1 && echo E2FSCK_OK
dd if="$RF" of="$IMG" bs=$BS seek=$((268435456/BS)) conv=notrunc status=none
rm -f "$RF"

sha256sum "$IMG" > "$IMG.sha256"
gzip -1 -f -k "$IMG"
ls -lh "$IMG" "$IMG.gz"
sha256sum "$IMG" "$IMG.gz" | tee "$IMG.gz.sha256"
echo DONE
