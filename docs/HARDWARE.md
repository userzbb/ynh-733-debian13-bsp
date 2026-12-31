# 硬件与启动链

硬件事实优先采用以下两个来源，按可信度排序：

1. **[linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS) 的 AI733 板级资料**：`lyw-OS/boards/ai-733/truth/`（fnOS 6.18.18 实机提取的真值 DTB/DTS，880 节点）以及 `lyw-OS/boards/ai-733/board.toml`、`dts/rk3588-ai-733.dts`。该仓记录 AI733 在 vendor 6.1 / iNextOS 上已实机验收（MCU 关机 2026-12-19、风扇 2026-12-27 等）。
2. **[linyueweia/ai](https://github.com/linyueweia/ai) 原厂逆向仓库**（本地忽略）：原厂 Debian/Android 镜像提取的 DTB/DTS、GPIO、MCU 脚本等，用于补充原始硬件事项；其 `boot-fdt.dtb` 已被 `lyw-OS` 证实有 PCIe `config` 段缺失问题，**不再用作本仓库 DTB**。

## 主板

| 项目 | 值 |
|---|---|
| 型号 | AI733 / YNH-733（音诺恒，innohi MCU 电源管理板） |
| SoC | Rockchip RK3588，4×Cortex-A76 + 4×Cortex-A55 |
| GPU / NPU | Mali-G610（vendor `MALI_BIFROST` / CSF）/ RKNPU 6 TOPS |
| 内存 | 8 GB LPDDR4X，板载不可扩展 |
| 存储 | 128 GB eMMC（`mmcblk2`，Linux 约 116.5 GiB）；TF 卡槽（`mmc1`/`sdmmc`） |
| 有线网络 | **2× RTL8168h，走 PCIe**：`0003:31:00.0` → eth0（LAN），`0002:21:00.0` → eth1；真值树中 `gmac0/gmac1` 为 disabled，不编造 PHY 参数 |
| 无线 | AP6398S，SDIO `mmc@fe2d0000`，`brcmfmac`；`WL_REG_ON=GPIO4_PC2`（低有效）；LPO 来自 `pcf8563` |
| 显示/视频 | HDMI OUT 走 HDMI1（`fdea0000`，`enable-gpios=GPIO3_PC7`）；有媒体解码/编码节点；HDMI IN 需实机再确认 |
| 扩展 | SATA0 已使能；USB2/USB3；多路 UART/I2C/PWM；`pcie2x1l0/l1` 用于两颗网卡，`pcie2x1l2` disabled |
| 供电 | 12 V DC；eMMC 板载 |

## 关键板级控制

### GPIO / 供电（7 个 gpio-hog）

`lyw-OS` 实机定位：两颗 RTL8168h 所在 PCIe 控制器必须先把板级供电拉高，否则 `PCIe Link Fail LTSSM is 0x3`。

| gpio bank / line | 名称 | 作用 |
|---|---|---|
| GPIO2_C3 | `ext_3V3` | 网卡/扩展 3.3V 使能 |
| GPIO2_B7 | `ext_12V` | 12V 扩展使能 |
| GPIO2_C0 | `ext_5V` | 5V 扩展使能 |
| GPIO0_C4 | `usb20_host_pwren1` | USB2 host 供电 |
| GPIO3_A4 | `usb_net_module_power` | USB 网络模块供电 |
| GPIO4_B0 | `usb30_host_pwren` | USB3 host 供电 |
| GPIO4_A5 | `vcc5v0_host_en` | 5V host 主开关 |

原厂私有 `gpio-innohi` 节点在真值树里是最小标记；本仓库的 `drivers/gpio-innohi.c` 仍按旧 `ai` 的 15 路子节点实现静态默认电平初始化。**新 DTS 的 7 个 hog 是本轮 DTB 的主要电源保障**，两者是否重复/冲突需上电验证。

### PCIe 网卡

- `pcie@fe170000`（`pcie2x1l0`）：`0002:21:00.0` → eth1；reset `GPIO1_B4` 高有效；`pinctrl` 单独 perstn 组；`vpcie3v3-supply = vcc3v3-pcie`
- `pcie@fe180000`（`pcie2x1l1`）：`0003:31:00.0` → eth0；reset `GPIO4_PA2` 高有效；同样保留独立 `config` reg 段（vendor 6.12 基类原生提供 `pcie-apb/pcie-dbi/config`）
- 驱动建议使用内核 `r8169`，并继续禁用 `r8168`；两颗 RTL8168h 的 EEPROM 无有效 MAC，`r8169`/`r8168` 都读不到（`ethtool -P` 为空，dmesg 会提示 random MAC）。按 `lyw-OS` 的实机结论，稳定 MAC 由 systemd `99-default.link` 的 `MACAddressPolicy=persistent` 按 machine-id 派生（重启稳定，machine-id 变则变），**不是驱动提供的 MAC**。

### MCU（i2c4 @ 0x40）

- 总线：`i2c@feac0000`，**必须用 `i2c4m3_xfer`（GPIO1_A2/A3）**，频率 50 kHz；默认 `m0` 引脚不通向 MCU
- compatible：`innohi,mcu_s105`；真值树只有 `compatible/reg/status`
- 关机帧（7 字节）：`01 00 00 00 ff 00 00`
- 原厂看门狗喂狗：`mcuDaemon.sh` 依赖 `/sys/devices/platform/misc_power_en/mcu`；主线/本仓 6.12 未实现该驱动与喂狗
- 本机方案：systemd 关机末段执行 `/usr/lib/systemd/system-shutdown/ai733-mcu-poweroff`（只对 `poweroff`/`halt` 发帧，`reboot` 不发）；另保留 `drivers/mcu_s105.c` 最小驱动（需 `mcu,system-power-controller` 才会注册 `pm_power_off`，新 DTS 未写该属性，因此实际由 hook 负责）

### 风扇

- `pwm1`：PWM1 m1，GPIO1_D3，period 50000 ns（20 kHz）
- `pwm-fan`：`cooling-levels = <0 50 100 150 200 255>`；iNextOS 产品曲线 `rockchip,temp-trips = <16000 1 22000 2 28000 3 34000 4 42000 5>`
- vendor 6.1 的 `rockchip-pwm` 只查找 `pinctrl-names = "active"`；编译到 6.12 需确认驱动是否同样要求（本仓库新 DTS 暂保留 `"active"`）
- `lyw-fn` 的 fnOS 6.18 线改为 `pinctrl-names = "default"`，并由用户态 `pwm-fancontrol.service` 读取 `/boot/board.json` 的 `fan` 段写 PWM；其 DTS 保留 `pwm-fan` 提供 hwmon，但不挂 `cooling-maps`，避免内核与用户态抢同一个 pwm1。本项目走 vendor 6.12，需按实际驱动确认采用哪一套。

### LED / 显示 / RTC / WiFi

- LED：绿灯 `LIGHT_BOARD_BLUE` ↔ GPIO2_B6，heartbeat；红灯 `LIGHT_BOARD_YELLOW` ↔ GPIO0_C5，默认 off
- RTC：`pcf8563@51` 在 `i2c6`，输出 32.768 kHz 给 AP6398S LPO
- 显示：`hdmi1` 使能 GPIO3_PC7；6.12 的 HDMI PHY 是 `hdptxphy0/1`（不是 lyw-OS 6.1 的 `hdptxphy_hdmi0/1`），本仓库 `configs/dts/rk3588-hdmi-display.dtsi` 已适配
- SDIO WiFi：`sdio` 节点使用 `mmc-pwrseq` + `clocks=<&pcf8563>`；`sdhci`（eMMC）为 mmc0，`sdmmc`（TF）为 mmc1，`sdio` 为 mmc2

### 音频（ES8388）与 NPU 三核

- `lyw-fn` 的 6.18 实机验证 DTS 补回了 ES8388 模拟音频：`i2c7@11` 启用 ES8388，`simple-audio-card` 绑定 `i2s0_8ch`，主线 `es8328` 驱动匹配 `everest,es8388`/`everest,es8328`，四路 supply 取 RK806 `bd_pldo_reg2/reg4`。能启动的旧 fnOS 树把 codec 留成 disabled、没有声卡。本仓库当前 DTS 还没有音频节点，见 [docs/DRIVER-TODO.md](DRIVER-TODO.md)。
- NPU：`lyw-fn` 的板级 DTS 使用三核聚合形态（`npu@fdab0000` 的 `pc/cna/core` 三段 reg + 三个中断，分核 `fdac`/`fdad` disabled），并设置 `core_mask` 为 `NPU_CORE_ALL`；本仓库 DTS 走 `rknpu` + `rknpu_mmu` 与 `rknpu-supply`，需要按实际 6.12 驱动验证是否需要同样的 `core_mask` 钉核。

## 启动链（当前 6.12.69 镜像）

镜像总大小 8 GiB，GPT：

| 偏移 / 分区 | 内容 |
|---|---|
| `0x8000` | `loader.bin`（RKNS：DDR init + SPL；DDR blob 必须 v1.18，来自 [lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards) / [lyw-rkweb](https://github.com/linyueweia/lyw-rkweb) 的 AI-733 板包记录） |
| `0x1000000` / `0x1020000` | `env0.bin` / `env1.bin`（U-Boot env 槽位） |
| p1 `AI_733_REC` @32 MiB | `recovery.ext4`，224 MiB |
| p2 `AI_733_SYS` @256 MiB | Debian 13 ext4 rootfs，约 7.7 GiB |

extlinux（U-Boot 读取）：

```text
kernel /boot/Image
fdt    /boot/vendor-boot-fdt.dtb   # 本轮已替换为新源 DTS 编译的 DTB
append root=PARTUUID=47e084a1-2804-479e-a3aa-fc6c88b2222c rootfstype=ext4 rootwait rw \
       console=ttyS2,1500000n8 earlycon=uart8250,mmio32,0xfeb50000 cma=256M
```

新 DTB 关键校验结果（本地产物）：

- `/serial@feb50000` = `okay`，`/chosen stdout-path = serial2:1500000n8`
- `/fiq-debugger` 不存在；`/dmc` = `disabled`
- `/pcie@fe170000`、`/pcie@fe180000` = `okay`，`reg-names = pcie-apb pcie-dbi config`
- `/gpio-innohi`、`/pwm@fd8b0010`、`/pwm-fan` = `okay`；LED label 正确

本轮构建只做了 DTB 校验和打包校验，尚未在 AI733 上电启动。

## 原厂系统参考

- 厂商 Debian 11：kernel `6.1.172-vendor-rk35xx`，eMMC rootfs，`linaro-alip`，Xorg 桌面
- 原厂 Android 12：kernel `5.10.160`，`userdata` 约 104 GiB 未导出
- 第三方 Armbian 26.11.3：kernel 同 6.1.172 vendor，板级节点比原厂少 151 个
- fnOS v1.1.31：kernel 6.18.18；本仓库只取了其 loader 参考；`lyw-OS` 的 `truth/` 来自 fnOS 实机提取
- `linyueweia/ai-ff`、`linyueweia/ai-ii` 目前在 GitHub 404/不可访问；`lyw-OS` 保存了它们重写后的 AI733 DTS/truth，新来源以 `lyw-OS` 为准
- `lyw-fn` 的 AI733 版本已在真机 TF 卡启动并进入 fnOS（2026-12-22），其 6.18 DTS 与本项目 6.12 DTS 的差异（ES8388、NPU `core_mask`、风扇 `default`）是当前最值得对照的参考；详见 [docs/SOURCES.md](SOURCES.md)
