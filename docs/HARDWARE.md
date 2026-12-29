# 硬件与启动链

以下事实来源：原厂 Debian 镜像/DTB 逆向分析仓库 `linyueweia/ai`（本仓库不含它）。完整节点/GPIO 列表请直接查阅该仓库的 `vendor/`、`mcu/`、`meta/HARDWARE-FACTS.md`。

## 主板

| 项目 | 值 |
|---|---|
| 型号 | AI733 / YNH-733（音诺恒） |
| SoC | Rockchip RK3588（8nm LP），4×Cortex-A76 2.4 GHz + 4×Cortex-A55 1.8 GHz |
| GPU | Mali-G610（vendor 驱动 `MALI_BIFROST`） |
| NPU | RKNPU，6 TOPS（INT4/INT8/INT16/FP16） |
| 内存 | 8 GB LPDDR4X（板载，不可扩展） |
| 存储 | 128 GB eMMC（`mmcblk2`，Linux 约 116.5 GiB），支持 TF（`mmc1`） |
| 网络 | 双千兆 RJ45；WiFi AP6398S（SDIO）+ BT；可选 4G/5G 模块 |
| 显示/视频 | HDMI OUT、HDMI IN（`hdmirx`）、LVDS/eDP/MIPI DSI、VbyOne；`pcie3x4` M.2（ynh733 默认 disabled，可打补丁启用） |
| 其他 | SATA、USB2/USB3、多路 UART/RS232/RS485、CAN、I2C、PWM、ADC、CSI 摄像头（GC2053/GC2093） |
| 供电 | 12 V DC；eMMC 板载 |

## 启动链（本仓库 6.12.69 镜像布局）

参考 `scripts/make-image-v612.sh`：

| 偏移 / 分区 | 内容 | 大小/说明 |
|---|---|---|
| `0x8000` | `loader.bin`（idbloader：DDR init + SPL） | RKNS 头 |
| `0x1000000` | `env0.bin`（U-Boot env） | 128 KiB 槽位 |
| `0x1020000` | `env1.bin`（U-Boot env 备份） | 128 KiB 槽位 |
| p1 `AI_733_REC`，起始 32 MiB | `recovery.ext4` | 224 MiB |
| p2 `AI_733_SYS`，起始 256 MiB | rootfs（ext4，`AI_733_SYS`） | 约 7.7 GiB |

镜像总大小 8 GiB，GPT；extlinux 由 U-Boot 读取，配置：

```text
kernel /boot/Image
fdt    /boot/vendor-boot-fdt.dtb
append root=PARTUUID=... rootfstype=ext4 rootwait rw \
       console=ttyS2,1500000n8 earlycon=uart8250,mmio32,0xfeb50000 cma=256M
```

## 原厂板级控制节点

### gpio-innohi（15 路）

原厂 DTB 根节点 `gpio-innohi`，15 个子节点控制整板电源域/LED/USB 供电/扩展 IO（详见 `ai/mcu/dts/vendor-gpio-innohi.dts`）：

| 子节点 | GPIO | 默认 |
|---|---|---|
| `ext_3V3` | GPIO2_C3 | 1 |
| `led_y` / `led_b` | GPIO0_C5 / GPIO2_B6 | 0→1 / 1→0（boot） |
| `ext_12V` / `ext_5V` | GPIO2_B7 / GPIO2_C0 | 1 |
| `vbyone_reset` | GPIO4_C1 | reset-gpios，延迟 50 |
| `usb20_host_pwren1/2` | GPIO0_C4 / GPIO3_B7 | 1 |
| `usb30_host_pwren` | GPIO4_B0 | 1 |
| `ext_uart_pwr` | GPIO4_C3 | 1 |
| `GPIO1`..`GPIO4` | GPIO4_C0 / GPIO4_B7 / GPIO1_A0 / GPIO1_A1 | 1 |
| `usb_net_module_power` | GPIO3_A4 | 1 |

### mcu_s105（i2c4 @ 0x40）

- 总线：i2c4（`feac0000`），引脚 `i2c4m3-xfer`（GPIO1_A3 / GPIO1_A2）
- compatible：`innohi,mcu_s105`
- 原厂属性：`wdt_timeout = 0x3c`（60 s）、`wdt_auto = 0x01`、`mcu,system-power-controller`、红外 NEC 码 `20df 0b` / `cc1d 00` / `ff 0f`
- 关机帧：`i2ctransfer -y 4 w7@0x40 01 00 00 00 ff 00 00`（7 字节）→ 立即断电
- 原厂看门狗喂狗：`mcuDaemon.sh` 每 3 s 写 `0`、再 3 s 写 `1` 到 `/sys/devices/platform/misc_power_en/mcu`
- 原厂 rootfs 的 `mcu.service` 拉起 `/usr/bin/mcuDaemon.sh`；Armbian 侧没有 `misc_power_en` 驱动时该脚本是孤儿

> 本仓库 6.12.69 的 `mcu_s105.c` 只实现关机帧，未实现喂狗；不要直接复制原厂 `mcuDaemon.sh`。

## 原厂系统镜像事实（参考）

- 厂商 Debian 11：内核 `6.1.172-vendor-rk35xx`，根文件系统在 eMMC，桌面 Xorg，`linaro-alip`
- Android 12：内核 `5.10.160`，导出镜像含 GPT/DTS/rootfs 配置，`userdata` 104 GiB 未导出
- Armbian 26.11.3：第三方移植，内核同 6.1.172 vendor，但比原厂少 151 个板级节点，缺 `gpio-innohi`/`mcu_s105` 驱动
- fnOS v1.1.31：第三方，内核 6.18.18；仓库中只提取了前 16 MiB loader
