#!/bin/sh
# AI733 MCU power frame: i2c4 m3 @ 0x40, 7 bytes; only poweroff/halt.
case "$1" in poweroff|halt) ;; *) exit 0 ;; esac
sync
for t in /usr/sbin/i2ctransfer /sbin/i2ctransfer /usr/bin/i2ctransfer; do
  [ -x "$t" ] || continue
  "$t" -y 4 w7@0x40 0x01 0x00 0x00 0x00 0xff 0x00 0x00 && break
done
sleep 1
exit 0
