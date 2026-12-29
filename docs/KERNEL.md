# 内核与驱动

## 版本选择

| 镜像 | 内核 | 来源 | 用途 |
|---|---|---|---|
| 主推镜像 | **6.12.69 vendor** | `rockchip-linux/kernel` `develop-6.12` | 尽量复刻原厂硬件能力（NPU/VPU/摄像头/音频/显示/HDMI IN/Mali） |
| 对照镜像 | 6.18.48 mainline | `ophub/linux-6.18.y`（commit `ce7e4720...`） | 简洁主线 CLI 系统，验证主线支持与网络/存储基础 |
| 参考/回退 | 6.1.172 vendor | 原厂 Debian 内核版本；Rockchip `develop-6.1` 同步下载 | 与仓库存档及原厂镜像版本一致，出问题时回退 |

Rockchip 公开仓库当前最新 vendor 分支是 `develop-6.12`（6.12.69），没有公开的 vendor 6.18/7.x。主线 6.18/7.x 不包含 Rockchip 的 NPU/VPU/摄像头/HDMI RX/Mali 等 vendor 驱动。

## 6.12.69 关键配置

完整配置文件：`configs/config-6.12.69`。要点：

| 配置 | 值 | 说明 |
|---|---|---|
| `CONFIG_ROCKCHIP_RKNPU` | y | NPU 内核驱动 |
| `CONFIG_MALI_BIFROST` | y | Mali-G610 GPU（`MALI_MIDGARD` 关闭） |
| `CONFIG_MALI_CSF_SUPPORT` | y | G610 CSF 支持；平台名 `rk` |
| `CONFIG_VIDEO_GC2053` | m | 摄像头 sensor |
| `CONFIG_VIDEO_GC2093` | m | 摄像头 sensor |
| `CONFIG_SND_SOC_ES8328` / `_I2C` | m | ES8388/ES8328 音频 codec |
| `CONFIG_TOUCHSCREEN_GOODIX` | y | 触摸屏 |
| `CONFIG_BRCMFMAC` | m | WiFi（替代 vendor `bcmdhd`） |
| `CONFIG_BCMDHD` | 关闭 | 缺 `fw_bcmdhd.bin` 固件 |
| `CONFIG_BOOT_CONFIG` 等 | 默认 | 6.12 `rockchip_linux_defconfig` 其余 vendor 配置 |

## 自写私有驱动

原厂音诺恒私有绑定在 Rockchip 开源内核里没有源码；本仓库实现了两个最小驱动（补丁在 `patches/`）：

### 1. `drivers/gpio/gpio-innohi.c`

- compatible：`gpio-innohi`
- 遍历原厂 DTB 的子节点（15 路），解析 `gpios` / `reset-gpios`、`default-mode`、`default-value`、`boot-value`、`reset-delay`
- 在 probe 时申请 GPIO 并设置方向/默认电平；用于 ext_3V3/ext_12V/ext_5V、LED、USB 供电、VBO reset、扩展 GPIO 等
- built-in（`obj-y`），由 `patches/0001-gpio-innohi.patch` 加入
- 限制：只做静态电平初始化；没有动态 sysfs 接口，未实测原厂行为差异（参考 `ai/mcu/dts/vendor-gpio-innohi.dts`）

### 2. `drivers/misc/mcu_s105.c`

- compatible：`innohi,mcu_s105`，I2C 地址 0x40（i2c4）
- 读取 `mcu,system-power-controller` 后注册 `pm_power_off`
- 关机：发送原厂帧 `01 00 00 00 ff 00 00`，等待 500 ms
- 读取/打印 `wdt_timeout`、`wdt_auto` 属性
- built-in，由 `patches/0002-mcu-s105.patch` 加入
- 限制：**看门狗喂狗未实现**；`/sys/devices/platform/misc_power_en/mcu` 接口、红外键码等未实现；需原厂内核二进制反汇编或实机抓包后补

## 原厂 DTB 的复用

6.12 镜像直接使用原厂 boot FIT 里的 `boot-fdt.dtb`（复制为 `vendor-boot-fdt.dtb`），并把它作为 extlinux 的 `fdt`。好处是保留原厂 `gpio-innohi`、`mcu_s105`、显示、WiFi、音频等全部节点；代价是它与 6.12 vendor 驱动的 binding 兼容性需实机验证（原厂内核为 6.1.172）。

## 主线 6.18.48 镜像

- 源码：`ophub/linux-6.18.y`，Makefile 6.18.48
- 构建机 gcc 13.3 交叉编译；配置文件 `configs/config-6.18.48`
- DTB：`rk3588-ai-733.dtb`（基于 lyw-rkdev-boards 主线化 DTS）
- 仅开启基础配置，**不含** RKNPU/MPP/Mali Bifrost/摄像头/ES8388/HDMI RX/私有 `innohi` 驱动等 vendor 功能
