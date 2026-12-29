# YNH-733 / AI733（RK3588）Debian 13 BSP

AI733 / YNH-733（RK3588）主板的 Linux 系统自编工程：Debian 13（trixie）rootfs + Rockchip vendor 6.12.69 LTS 内核 + 原厂设备树，另保留一版主线 6.18.48 镜像用于对照。

> 状态：镜像已构建完成，**尚未实机验证**。硬件相关行为以板子实测为准；已知缺口见 [docs/STATUS.md](docs/STATUS.md)。

## 当前产物

产物在 `build-output/`（大文件未纳入 git，保留在本机）：

| 文件 | 说明 | SHA256 |
|---|---|---|
| `ai733-debian13-vendor6.12.69.img.gz` | Debian 13 + Rockchip vendor 6.12.69（356 MB，解压 8 GiB） | `2581c1d1e81b795f765e7b0ca30cebc57d52b1f833bd73efdd767d099fad6190` |
| `ai733-debian13-6.18.48.img.gz` | Debian 13 + 主线 6.18.48，基础 CLI 镜像（约 402 MB） | 旧版归档 |
| `rk3588-ai-733.dtb` | 主线 6.18 镜像使用的 DTB | — |

完整 SHA256 文件见 `build-output/*.sha256`。

## 硬件概要

- SoC：Rockchip RK3588，4×Cortex-A76 + 4×Cortex-A55，Mali-G610，NPU 6 TOPS
- 内存：8 GB LPDDR4X；存储：128 GB eMMC（`mmcblk2`）
- 网络：双千兆以太网，AP6398S WiFi/BT（SDIO）
- 接口：HDMI IN/OUT、SATA、M.2 PCIe 3.0 ×4（ynh733 默认 disabled）、USB、多路 UART/CAN/I2C/PWM
- 板载控制：`gpio-innohi`（15 路 GPIO/电源/LED/USB 供电）、`innohi,mcu_s105`（i2c4 @ 0x40，关机/看门狗）
- 原厂系统：厂商 Debian 11（内核 `6.1.172-vendor-rk35xx`）和 Android 12（5.10.160）

更完整的硬件/总线/GPIO/MCU 事实见 [docs/HARDWARE.md](docs/HARDWARE.md)，原始逆向分析资料见 [linyueweia/ai](https://github.com/linyueweia/ai)（本仓库不包含 `ai/`）。

## 目录结构

```text
.
├── README.md
├── build-output/               本地构建产物（大镜像 gitignore，保留 sha256 与 DTB）
├── configs/                    6.12.69 / 6.18.48 内核配置、extlinux 配置、Makefile 修改件
├── docs/                       构建、内核、硬件、刷机、状态与参考来源
├── drivers/                    自写私有驱动源码：gpio-innohi.c、mcu_s105.c
├── fw/                         构建 rootfs 使用的 WiFi/regulatory 固件
├── patches/                    把私有驱动打进 Rockchip 6.12.69 的补丁
├── scripts/                    rootfs 准备、内核模块安装、镜像打包脚本（面向 Ubuntu VM）
├── upstream-refs/              上游参考仓库快照（lyw-rkdev-boards、RKdev）
├── ai/                         [已忽略] 原厂逆向分析仓库，不纳入本仓库
└── venv/                       [已忽略] 主机侧 SSH 自动化 Python 环境
```

## 文档

- [docs/BUILD.md](docs/BUILD.md)：工具链、内核编译、rootfs、镜像打包完整步骤
- [docs/KERNEL.md](docs/KERNEL.md)：6.12.69 vendor 内核配置、补丁驱动与缺口
- [docs/HARDWARE.md](docs/HARDWARE.md)：AI733 硬件事实、启动链与分区布局
- [docs/FLASHING.md](docs/FLASHING.md)：校验、写 SD/eMMC、串口调试与首次启动
- [docs/STATUS.md](docs/STATUS.md)：当前进度、未验证项、待办与下一步
- [docs/SOURCES.md](docs/SOURCES.md)：上游仓库、版本、公开 issue/PR 与参考资料

## 快速开始

```bash
# 校验镜像
sha256sum -c build-output/ai733-debian13-vendor6.12.69.img.gz.sha256

# 写入 SD 卡（先 lsblk 确认设备名，别写错盘）
gzip -dc build-output/ai733-debian13-vendor6.12.69.img.gz \
  | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress

# 串口：ttyS2，1500000 8N1
```

首次启动前请确认串口日志；默认普通账号由构建 rootfs 时配置，首次登录后立即修改密码。

## 已知限制

- 没有板子实机验证；驱动绑定、显示、音频、NPU、摄像头均待上电确认。
- `mcu_s105` 只实现了关机帧，原厂 `misc_power_en/mcu` 看门狗喂狗协议未实现。
- WiFi 使用 mainline `brcmfmac` 替代原厂 `bcmdhd`；缺 `fw_bcmdhd.bin`。
- 缺原厂 `libmali`、RKNN Runtime/MPP 用户态库等闭源用户态组件。
- 主线 6.18.48 镜像不含 Rockchip vendor 驱动（NPU/VPU/摄像头/音频/MCU 等）。

## 参考与致谢

- 原厂硬件事实与逆向提取：[linyueweia/ai](https://github.com/linyueweia/ai)
- Rockchip 内核源码：[rockchip-linux/kernel](https://github.com/rockchip-linux/kernel) `develop-6.12` / `develop-6.1`
- 主线板包：[linyueweia/lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards)
- RKdev 恢复系统：[dqsq2e2/RKdev](https://github.com/dqsq2e2/RKdev)
- 公开 issue/PR：[ai#1](https://github.com/linyueweia/ai/issues/1)、[ai#2](https://github.com/linyueweia/ai/pull/2)
