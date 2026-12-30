# 校验、刷写与启动调试

## 1. 校验当前镜像

```bash
cd build-output
sha256sum -c ai733-debian13-vendor6.12.69.img.gz.sha256
gzip -dc ai733-debian13-vendor6.12.69.img.gz | sha256sum
# 应为 42afa730c1be4cbc9dcbfd361d05943fef32238ab1f74bd05fbf0964113225b6
```

当前镜像 SHA256：

- `.img.gz`：`0709b7214872b19a61762476ae972d99f521683370acaa8d03e6cc256f4a23dc`
- 解压 `.img`：`42afa730c1be4cbc9dcbfd361d05943fef32238ab1f74bd05fbf0964113225b6`
- PARTUUID：`3bff8d4d-ab01-4923-ae35-faa56aafa5ef`

## 2. 写 SD 卡（推荐先验证）

在 Linux 主机或 Ubuntu VM：

```bash
lsblk -o NAME,SIZE,MODEL,TRAN
# 确认目标盘（例如 /dev/sdX 或 /dev/mmcblk0），不要写系统盘
sudo umount /dev/sdX* 2>/dev/null || true
gzip -dc ai733-debian13-vendor6.12.69.img.gz \
  | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync
```

- Windows 上用 Rufus/Win32DiskImager 的“写镜像”模式，不要格式化。
- 写卡后插 TF 槽（`mmc1`/`sdmmc`），串口观察启动；若 eMMC 原厂 loader 卡在 NVMe 探测，先插 SD 启动。

## 3. 写 eMMC（先确认有原厂备份）

镜像只 8 GiB，直接写 eMMC 会覆盖原厂系统；先确认已备份原厂关键数据（boot 分区、`/lib/modules`、firmware 等）。

```bash
# 在能启动的 SD 系统里
lsblk                      # 确认 eMMC 为 mmcblk2，容量约 116.5 GiB
sudo dd if=/dev/zero of=/dev/mmcblk2 bs=4M count=1 conv=fsync   # 可选：清 GPT
sudo gzip -dc /path/ai733-debian13-vendor6.12.69.img.gz \
  | sudo dd of=/dev/mmcblk2 bs=4M conv=fsync status=progress
sudo blockdev --rereadpt /dev/mmcblk2
```

> 8 GiB 镜像写 128 GB eMMC 后，剩余空间不会自动变成分区；需要时自行扩展分区或另建分区。

## 4. 串口调试

- 调试串口：`ttyS2`，**1500000 8N1**（`/dev/ttyUSB0` 等）
- 接线：GND/TX/RX 交叉，3.3V 逻辑；建议 `picocom -b 1500000 /dev/ttyUSB0`
- U-Boot 看 `boot_targets`；SD 是 `mmc1`，eMMC 是 `mmc0`（loader 见 `docs/HARDWARE.md`）
- 新 DTB 已去掉 `fiq-debugger`，串口应走 8250 `ttyS2`；若仍无输出，先检查 extlinux 的 `fdt` 指向和 DTB 是否写入

## 5. 首次启动检查点

1. U-Boot 加载 `/boot/Image` 与 `/boot/vendor-boot-fdt.dtb`（U-Boot 串口日志）
2. 内核日志：`Linux version 6.12.69`；`serial@feb50000` / `ttyS2`；`rk-pcie fe170000/fe180000`（不应有 `Missing *config* reg space`）；`mmcblk2`
3. 登录后：

```bash
uname -a
lsblk
dmesg | grep -Ei 'mcu|innohi|mali|rknpu|brcm|es8328|gc20|pcie|r8169|pwm|led'
ip -br link
i2cdetect -y 4             # 应看到 0x40（i2c4 m3）
ethtool -P eth0; ethtool -P eth1   # 期望稳定 MAC
cat /sys/class/leds/*/trigger | head
cat /sys/class/hwmon/*/name
```

4. 关机/重启验证：
   - `poweroff`：应由 `/usr/lib/systemd/system-shutdown/ai733-mcu-poweroff` 发 MCU 帧后真正断电（不再自动上电）
   - `reboot`：hook 不发帧，应正常重启
5. 期望 LED：绿灯（`LIGHT_BOARD_BLUE`）heartbeat 闪，红灯（`LIGHT_BOARD_YELLOW`）熄灭

## 6. 回退

- 保留原厂 eMMC 备份或只备份 boot/rootfs；需要时可刷回。
- 当前仓库只维护 vendor 6.12.69 一个版本；旧 mainline 6.18 镜像已删除。
- 若 6.12 镜像启动失败，可用 `lyw-OS` 记录的 vendor 6.1/原厂 6.1.172 思路作对照，或按 [docs/HARDWARE.md](HARDWARE.md) 的启动链清单逐层定位。
