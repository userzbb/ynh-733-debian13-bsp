# YNH-733 / AI733（RK3588）Debian 13 BSP

AI733 / YNH-733（RK3588）主板的 Linux 自编工程：**Debian 13（trixie）rootfs + Rockchip vendor 6.12.69 LTS 内核**，只保留一个可用版本。板级设备树已从旧 `ai` 反编译树切换到 `lyw-OS/boards/ai-733` 的硬件事实与源码形态 DTS（适配 vendor 6.12）。

> 状态：2026-12-31 已用新 DTS + MCU 关机 hook 重新打包镜像；**尚未在本机实机验证**。AI733 的 vendor 6.1 / iNextOS 侧已有实机验收记录（见 `lyw-OS/boards/ai-733/docs/README.md`），本仓库的 6.12 镜像仍需串口验证，见 [docs/STATUS.md](docs/STATUS.md)。

## 当前产物

`build-output/`（大镜像未纳入 git，保留在本机）：

| 文件 | 说明 | SHA256 |
|---|---|---|
| `ai733-debian13-vendor6.12.69.img.gz` | Debian 13 + vendor 6.12.69，357 MB（解压 8 GiB） | `3d3ef06bb4fa776a8e6e7646da6bd15078833070949ee8acfad5f3deb4802566` |
| `ai733-debian13-vendor6.12.69.img`（解压后） | 8 GiB 磁盘镜像 | `e4ef00da8940d1ea4996ae43ae9b778a2d13143bc0b20af4858de64dc2e6b84f` |
| `rk3588-ai-733.dtb` / `vendor-boot-fdt.dtb` | 新源 DTS 编译出的 279 KB DTB | 文件随 `build-output/` |
| `*.sha256` | 镜像校验文件 | 与上表一致 |

镜像的 rootfs 分区 PARTUUID：`47e084a1-2804-479e-a3aa-fc6c88b2222c`。

## 硬件概要（已按 `lyw-OS` 真值修正）

- SoC：Rockchip RK3588，4×Cortex-A76 + 4×Cortex-A55，Mali-G610，NPU 6 TOPS
- 内存：8 GB LPDDR4X；存储：128 GB eMMC（Linux `mmcblk2`，约 116.5 GiB）
- 有线网络：**两颗 RTL8168h 走 PCIe**（`0003:31:00.0` → eth0，`0002:21:00.0` → eth1）；板载 GMAC 在真值树中为 disabled；网卡供电依赖 7 个 `gpio-hog`
- 无线：AP6398S，SDIO（`mmc@fe2d0000`，brcmfmac，`WL_REG_ON=GPIO4_PC2`）
- 板级控制：i2c4 **m3**（GPIO1_A2/A3）@0x40 的 MCU；PWM1 m1 风扇；两颗 LED（GPIO2_B6 / GPIO0_C5）
- 原厂系统：厂商 Debian 11（`6.1.172-vendor-rk35xx`）、Android 12（`5.10.160`）

硬件与启动链细节见 [docs/HARDWARE.md](docs/HARDWARE.md)；旧 `ai` 仓库的 `boot-fdt.dtb` 已知 PCIe `config` reg 缺失，不再作为 DTB 来源。

## 目录结构

```text
.
├── README.md
├── build-output/               当前唯一镜像的 sha256、DTB（大文件 gitignore）
├── configs/                    6.12.69 配置、extlinux/partuuid 样例
│   ├── dts/                    vendor 6.12 适配后的 DTS 三件套
│   └── ai733-mcu-poweroff.sh   MCU 关机 hook
├── docs/                       构建、内核、硬件、刷机、状态、来源
├── drivers/                    自写驱动：gpio-innohi.c、mcu_s105.c
├── fw/                         WiFi/regulatory 固件输入
├── patches/                    私有驱动内核补丁
├── scripts/                    rootfs/镜像打包脚本（路径集中在 common.sh）
├── lyw-OS/                     [本地克隆，已 gitignore] iNextOS AI733 板级资料
├── ai/                         [本地逆向资料，已 gitignore]
└── venv/                       [本地 SSH 自动化环境，已 gitignore]
```

## 文档

- [docs/BUILD.md](docs/BUILD.md)：内核、DTS 编译、rootfs、镜像打包
- [docs/KERNEL.md](docs/KERNEL.md)：6.12.69 配置、DTS 迁移、私有驱动与缺口
- [docs/HARDWARE.md](docs/HARDWARE.md)：AI733 硬件事实、启动链、引脚与外设
- [docs/FLASHING.md](docs/FLASHING.md)：校验、写 SD/eMMC、串口与首次启动检查
- [docs/STATUS.md](docs/STATUS.md)：当前进度、未验证项、待办
- [docs/DRIVER-TODO.md](docs/DRIVER-TODO.md)：驱动待做项与实机验收清单
- [docs/SOURCES.md](docs/SOURCES.md)：上游仓库、提交、issue/PR 与参考资料

## 快速开始

```bash
cd build-output
sha256sum -c ai733-debian13-vendor6.12.69.img.gz.sha256

# 写入 SD 卡前先确认设备名：lsblk
gzip -dc ai733-debian13-vendor6.12.69.img.gz \
  | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress

# 串口：ttyS2，1500000 8N1
```

首次启动前请看串口日志；首启后立即修改默认密码。

## 已知限制

- 尚未在本机 AI733 上实机验证；新 DTS/6.12 组合的启动结果是当前最大未知项。
- `gpio-innohi` 目前只做静态默认电平；新 DTS 的 7 个 gpio-hog 与旧 15 路节点之间的关系需实机确认。
- `mcu_s105` 驱动只实现关机帧；原厂 `misc_power_en/mcu` 看门狗喂狗协议未实现。镜像另装了用户态 shutdown hook（`configs/ai733-mcu-poweroff.sh`），只对 `poweroff`/`halt` 发帧。
- WiFi 使用 brcmfmac（缺原厂 `fw_bcmdhd.bin`）；`libmali`、RKNN Runtime、MPP 用户态库未纳入。
- 新 DTS 的 HDMI/显示已按 6.12 标签适配，但未上电测试；风扇/PCIe 供电等以实机为准。

## 参考与致谢

- iNextOS / vendor 6.1 AI733 板级资料：[linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS)（本地克隆，commit `477ba0c`）
- fnOS / 6.18 AI733 板级资料（ES8388、NPU `core_mask`、用户态风扇/LED）：[linyueweia/lyw-fn](https://github.com/linyueweia/lyw-fn)
- RKdev 主线板包（DDR v1.18、U-Boot overlay、rootfs init）：[linyueweia/lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards)
- U-Boot Web 刷机参考：[linyueweia/lyw-rkweb](https://github.com/linyueweia/lyw-rkweb)
- fnOS 通用 arm64 基镜像：[linyueweia/fnnas-base-images](https://github.com/linyueweia/fnnas-base-images)
- 原厂逆向提取：[linyueweia/ai](https://github.com/linyueweia/ai)
- Rockchip 内核：[rockchip-linux/kernel](https://github.com/rockchip-linux/kernel) `develop-6.12`（6.12.69）
- 恢复系统：[dqsq2e2/RKdev](https://github.com/dqsq2e2/RKdev)
- 公开 issue/PR：[ai#1](https://github.com/linyueweia/ai/issues/1)、[ai#2](https://github.com/linyueweia/ai/pull/2)
- 相关仓库逐项梳理：[docs/SOURCES.md](docs/SOURCES.md)
