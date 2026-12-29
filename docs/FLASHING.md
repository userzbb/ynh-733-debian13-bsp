# 校验、刷写与启动调试

## 1. 校验

```bash
cd build-output
sha256sum -c ai733-debian13-vendor6.12.69.img.gz.sha256
# 解压后再校验
gzip -dc ai733-debian13-vendor6.12.69.img.gz | sha256sum
# 应等于 ai733-debian13-vendor6.12.69.img.sha256 里的值：
# 15b9cdcec72cc59446bdff76fe7fe2b8f17988bbcd0c4cbcc0cdf37ee82edc97
```

## 2. 写 SD 卡（推荐先验证）

在 Linux 主机或 Ubuntu VM 中：

```bash
lsblk -o NAME,SIZE,MODEL,TRAN
# 确认目标盘（例如 /dev/sdX 或 /dev/mmcblk0），注意不要写到系统盘
sudo umount /dev/sdX* 2>/dev/null || true
gzip -dc ai733-debian13-vendor6.12.69.img.gz \
  | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync
```

- 不要在 Windows 上用“格式化”方式写；用 `dd`/Win32DiskImager/Rufus 的“写镜像”模式。
- 写卡后拔卡插入 AI733 的 TF 槽，上电；先看串口决定是否从 SD 启动。

## 3. 写 eMMC（在 SD 启动的系统里）

镜像自带 8 GiB GPT，直接整盘写 eMMC 会覆盖原厂系统，**先确认已有原厂备份**。

```bash
# 在能启动的 SD 系统里，确认 eMMC 是 mmcblk2（lsblk 看容量 116.5G）
lsblk
sudo dd if=/dev/zero of=/dev/mmcblk2 bs=4M count=1 conv=fsync   # 可选：清 GPT
sudo gzip -dc ai733-debian13-vendor6.12.69.img.gz | sudo dd of=/dev/mmcblk2 bs=4M conv=fsync status=progress
sudo blockdev --rereadpt /dev/mmcblk2
```

USB OTG/Maskrom 也可用 `rkdeveloptool` 写，但要分别处理 loader/分区；整盘镜像优先 `dd`。

> 注意：8 GiB 镜像写入 128 GB eMMC 后，系统分区只占约 7.7 GiB；剩余空间不会自动成为可用分区。需要时自行扩展分区或另建分区挂载。

## 4. 串口调试

- 板子调试串口：`/dev/ttyS2`，**1500000 8N1**
- 常见适配器：CH340/CP2102/FT232 USB-TTL（3.3V 逻辑）；接 GND/TX/RX，注意交叉
- 建议先用 `picocom -b 1500000 /dev/ttyUSB0` 或 `screen /dev/ttyUSB0 1500000`
- U-Boot 阶段若输出 `boot_targets`，确认 SD（`mmc1`）/eMMC（`mmc0`）顺序；若 eMMC 原厂 loader 卡在 NVMe 探测，先插 SD 启动或按 `ai/meta/boot-hang-boot-targets.md` 打补丁

## 5. 首次启动观察点

1. U-Boot 读取 `extlinux.conf`，加载 `/boot/Image` 与 `/boot/vendor-boot-fdt.dtb`
2. 内核日志检查：`Linux version 6.12.69`、`mmcblk2`、`brcmfmac`、`mali`/`rknpu`、`gpio-innohi`、`mcu_s105`
3. 登录后：
   ```bash
   uname -a
   lsblk
   dmesg | grep -Ei 'mcu|innohi|mali|rknpu|brcm|es8328|gc20'
   ip -br link
   i2cdetect -y 4     # 应看到 0x40
   ```
4. 首次登录后立即改默认密码；确认 `systemd` 服务正常、关机不会挂死（`poweroff` 由 `mcu_s105` 发帧）。

## 6. 回退

- 保留原厂 EMMC 备份（或只备份 boot 分区/rootfs），需要时可刷回。
- 仓库仍有主线 6.18.48 镜像（`build-output/ai733-debian13-6.18.48.img.gz`），仅用于基础主线验证。
- 原厂 loader/nvme 卡死问题参见 `ai/meta/boot-hang-boot-targets.md`；本镜像使用的是 RKdev/主线 loader+env，不要随意混用三份原厂 loader。
