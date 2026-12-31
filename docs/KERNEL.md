# 内核与驱动

## 当前唯一版本

| 项目 | 值 |
|---|---|
| 内核 | **Rockchip vendor 6.12.69 LTS** |
| 源码 | `rockchip-linux/kernel` `develop-6.12` |
| 构建树 | `$VENDOR612_DIR`（默认 `$BUILD_DIR/vendor-6.12`） |
| 配置文件 | `configs/config-6.12.69` |
| 启动 DTB | 由 `configs/dts/` 的 AI733 源码 DTS 编译，安装为 `/boot/vendor-boot-fdt.dtb` |
| 镜像 | `build-output/ai733-debian13-vendor6.12.69.img.gz` |

旧的 vendor 6.1 仅作对照/回退参考；旧的 mainline 6.18.48 镜像和配置已从本仓库删除。

## DTS 迁移：从 [linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS) / [linyueweia/lyw-fn](https://github.com/linyueweia/lyw-fn) 到 vendor 6.12

旧镜像用的 `ai/vendor/dts/boot-fdt.dtb` 是 11719 行反编译树，已被 `lyw-OS` 实机证明缺少 PCIe 的 `config` reg 段，会触发：

```text
rk-pcie fe170000.pcie: Missing *config* reg space
rk-pcie fe170000.pcie: failed to initialize host
rk_pcie_remove+... Oops → Kernel panic
```

另外旧树来自含 `rk3588-linux.dtsi` 的体系，会带入 `fiq-debugger`、`dmc`、`optee`、`ramoops` 等节点，造成 `Starting kernel ...` 后串口零输出或 DDR 调频异常。

当前 DTB 源在 `configs/dts/`，来自 `lyw-OS/boards/ai-733/dts/rk3588-ai-733.dts` + `common/dts/`，按 vendor 6.12 适配：

- 只 `#include "rk3588.dtsi"` + `"rk3588-rk806-single.dtsi"`；**不 include `rk3588-linux.dtsi`**
- 控制台：`uart2` okay，`pinctrl-0 = <&uart2m0_xfer>`，`/chosen/stdout-path = "serial2:1500000n8"`；无 `fiq-debugger`、`/dmc = disabled`
- PCIe：`pcie2x1l0/l1` 用独立 PERST# pinctrl（`GPIO1_B4` / `GPIO4_PA2`），`vcc3v3-pcie` 常开，基类保留 `pcie-apb/pcie-dbi/config` 三段 reg
- 7 个 `gpio-hog`：`ext_3V3`、`ext_12V`、`ext_5V`、`usb20_host_pwren1`、`usb_net_module_power`、`usb30_host_pwren`、`vcc5v0_host_en`
- 网卡：`gmac0/1 disabled`；两个 RTL8168h 由 PCIe 驱动（优先 `r8169`）
- MCU：`i2c4` 用 `i2c4m3_xfer`（GPIO1_A2/A3）、50 kHz，`mcu_s105@40`；真值树只有 `compatible/reg/status`，没有 `mcu,system-power-controller`
- 风扇：`&pwm1` `pinctrl-names = "active"`，`pwm-fan` 6 档，温控 16/22/28/34/42℃；6.12 的 `rockchip-pwm` 属性需实机确认。注意 `lyw-fn` 的 6.18/fnOS 线用 `pinctrl-names = "default"`，并由用户态 `pwm-fancontrol.service` 调 PWM；vendor 6.1 与主线 6.18 不能互抄，6.12 以实际驱动要求为准
- 显示/HDMI：6.12 只有 `hdptxphy0/1` 两个 PHY label，没有 6.1 的 `hdptxphy_hdmi0/1`；已在 `configs/dts/rk3588-hdmi-display.dtsi` 中改为 `&hdptxphy0/1` 并使能，`&hdptxphy0/1` 在板级 DTS 中也标为 okay
- WiFi：AP6398S SDIO、`sdio-pwrseq`、`pcf8563` 32 kHz 时钟
- LED：`LIGHT_BOARD_BLUE`（GPIO2_B6，heartbeat）/ `LIGHT_BOARD_YELLOW`（GPIO0_C5，off）

本轮 DTB 校验（编译后 `fdtget`）：`uart2 okay`、`stdout-path serial2:1500000n8`、无 `fiq-debugger`、`dmc disabled`、两个 PCIe `okay` 且 `reg-names` 含 `config`、`gpio-innohi`/`pwm`/`pwm-fan` okay、LED label 正确。**未上电验证**。

## 6.12.69 关键配置

完整配置文件：`configs/config-6.12.69`。要点：

| 配置 | 值 | 说明 |
|---|---|---|
| `CONFIG_ROCKCHIP_RKNPU` | y | NPU |
| `CONFIG_MALI_BIFROST` | y | Mali-G610（`MALI_MIDGARD` 关闭） |
| `CONFIG_MALI_CSF_SUPPORT` | y | G610 CSF；平台 `rk` |
| `CONFIG_VIDEO_GC2053` / `GC2093` | m | 摄像头 sensor |
| `CONFIG_SND_SOC_ES8328` / `_I2C` | m | 音频 codec |
| `CONFIG_TOUCHSCREEN_GOODIX` | y | 触摸屏 |
| `CONFIG_BRCMFMAC` | m | WiFi（替代 vendor `bcmdhd`） |
| `CONFIG_BCMDHD` | 关闭 | 缺原厂 `fw_bcmdhd.bin` |
| `CONFIG_I2C_CHARDEV` | y | `/dev/i2c-4` 供 MCU hook 使用 |
| `CONFIG_SENSORS_PWM_FAN` | y | 风扇 `pwm-fan`/hwmon |
| `CONFIG_RTC_DRV_PCF8563` | y | 板载 RTC，并给 AP6398S 提供 32.768 kHz LPO |
| `CONFIG_R8169` | m | 两颗 RTL8168h（PCIe）网卡驱动 |
| `CONFIG_LEDS_TRIGGERS` / `LEDS_TRIGGER_HEARTBEAT` | y | 绿灯 heartbeat 触发 |

## 自写私有驱动

原厂私有绑定不在 Rockchip 开源内核中：

1. `drivers/gpio/gpio-innohi.c`
   - compatible `gpio-innohi`，解析旧 15 路子节点的 `gpios`/`reset-gpios`/`default-mode`/`default-value`/`boot-value`/`reset-delay`
   - 新 DTS 的真值树只有最小 `gpio-innohi` 节点，实际电源由 7 个 `gpio-hog` 负责；本驱动是否仍有实际作用/是否与 hog 冲突需实机确认
2. `drivers/misc/mcu_s105.c`
   - compatible `innohi,mcu_s105`；只有 DTS 写 `mcu,system-power-controller` 才注册 `pm_power_off`
   - 关机帧：`01 00 00 00 ff 00 00`；看门狗喂狗未实现
   - 新 DTS 未写 `mcu,system-power-controller`，**当前关机依赖 `configs/ai733-mcu-poweroff.sh` 用户态 hook**（安装到 `/usr/lib/systemd/system-shutdown/ai733-mcu-poweroff`，仅 `poweroff`/`halt` 发送，`reboot` 跳过）

## 尚未补齐

- 原厂 `misc_power_en/mcu` 看门狗喂狗协议；`mcuDaemon.sh` 不能直接搬（依赖缺失的平台驱动）
- 原厂 `fw_bcmdhd.bin`、bcmdhd 用户态/AP 模式验证
- `libmali`、RKNN Runtime、MPP/RKAIQ 用户态闭源库
- 实机串口日志、音频/摄像头/NPU/VPU/HDMI 全链路验证
- `lyw-OS` 的 vendor 6.1 板级验收是在 iNextOS 上完成的；本仓库 6.12 需要对 DTS 属性兼容性逐项验证
- 对照 `lyw-fn` 的 6.18 实机 DTS 补齐/验证：ES8388 模拟音频节点（`i2c7@11` + `simple-audio-card` 绑定 `i2s0_8ch`，RK806 `bd_pldo_reg2/reg4` 供电）和 NPU `core_mask = NPU_CORE_ALL`；当前 `configs/dts/` 还没有这些配置
- `lyw-rkdev-boards` / `lyw-rkweb` 明确 DDR blob 必须使用 v1.18（v1.20/v1.24 在 SPL 前失败）；更换 loader 时不能混合 DDR 版本
