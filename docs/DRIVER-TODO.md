# 驱动待做项（Driver TODO）

更新时间：2026-12-31

当前镜像：`build-output/ai733-debian13-vendor6.12.69.img.gz`（Debian 13 + Rockchip vendor 6.12.69）。
目标：在不换系统版本的前提下，把 AI733 的原厂硬件能力逐项补齐；以下条目按优先级排列。

> 参考仓库：[linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS)（vendor 6.1）、[linyueweia/lyw-fn](https://github.com/linyueweia/lyw-fn)（6.18/fnOS）、[linyueweia/lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards)（板包/loader）、[linyueweia/lyw-rkweb](https://github.com/linyueweia/lyw-rkweb)（U-Boot Web 刷机）、[linyueweia/ai](https://github.com/linyueweia/ai)、[rockchip-linux/kernel](https://github.com/rockchip-linux/kernel)。
> `ai-ff` / `ai-ii` 已不可访问（GitHub 404），不作为可用仓库；只作为 `lyw-OS` 文档中的历史引用。所有相关仓库目前都没有 `gpio-innohi` / `mcu_s105` / `misc_power_en` 驱动源码。

## P0：必须先做（能否稳定运行）

### 1. 实机启动验证
- 现状：镜像已编译/打包并通过静态校验，**尚未上 AI733 实机**。
- 待做：SD 启动 → 串口 `ttyS2@1500000` → 确认 extlinux / 新 DTB / 6.12.69 内核；逐项跑 `docs/FLASHING.md` 检查。
- 验收：串口到多用户登录；无 PCIe Oops、无挂根、无 `fiq-debugger` 占用。

### 2. `misc_power_en/mcu` 看门狗喂狗协议
- 现状：本仓库没有原厂 `misc_power_en` 平台驱动，也没有喂狗；`mcuDaemon.sh` 不能直接搬；`mcu_s105.c` 只做最小关机帧。
- 待做：
  - 从原厂 boot 分区/内核模块反汇编或实机抓 i2c/GPIO，确认看门狗使能/喂狗寄存器；
  - 实现内核平台驱动（暴露 `/sys/devices/platform/misc_power_en/mcu`）或可靠用户态协议；
  - 验证默认是否自动启狗、超时 60 s 是否真的复位。
- 验收：连续运行 > 2 分钟不意外断电；模拟喂狗停止时按预期保护；`poweroff` 断电、`reboot` 正常重启。

### 3. `mcu_s105` / 关机 hook 收敛
- 现状：`drivers/misc/mcu_s105.c` 只有带 `mcu,system-power-controller` 才注册 `pm_power_off`；新 DTS 没写该属性，实际由 `configs/ai733-mcu-poweroff.sh`（安装到 `/usr/lib/systemd/system-shutdown/`）发帧。
- 待做：统一关机策略；确认 i2c4 m3（50 kHz）、0x40 地址；测试 `poweroff`/`halt`/`reboot`/`kexec`；必要时补 `mcu_s105` 属性或删除重复功能。
- 验收：点关机不再自动上电；`reboot` 不会变成断电。

### 4. `gpio-innohi` 与 7 个 gpio-hog
- 现状：新 DTS 有 7 个 `gpio-hog`（ext_3V3/ext_12V/ext_5V/USB 供电/网卡模块供电）；`gpio-innohi.c` 仍按旧 `ai` 的 15 路子节点做静态默认电平。
- 待做：实机确认电源轨、网卡供电、USB 供电是否正常；确认 `gpio-innohi` 驱动是否还有实际作用、是否与 hog 冲突；如需动态控制，补 sysfs/接口并对照原厂行为。
- 验收：两颗 PCIe 网卡均能 Link Up；USB host 供电正常；无 GPIO request 冲突日志。

### 5. WiFi：AP6398S / brcmfmac vs bcmdhd
- 现状：配置为 `CONFIG_BRCMFMAC=m` + SDIO，`CONFIG_BCMDHD` 关闭；缺原厂 `fw_bcmdhd.bin`/NVRAm；rootfs 有 Debian brcm 固件。
- 待做：
  - 验证 `wlan0` 是否出现、STA 关联、AP 模式、吞吐、功耗；
  - 若 brcmfmac 不兼容：提取原厂 AP6398S bcmdhd 固件/NVRAM/模块或要求厂商提供；
  - 补 `wireless-bluetooth`/UART 节点并验证蓝牙 `hciattach`（当前配置有 `BT_HCIUART`/`BT_HCIUART_BCM`）。
- 验收：`iw dev` 出现 `wlan0` 并稳定连接；需要 AP 时能起热点；`hciconfig`/`bluetoothctl` 可见控制器。

## P1：补齐 DTS 中缺失的原厂外设节点

> 新 `configs/dts/rk3588-ai-733.dts` 以 `lyw-OS` 的 iNextOS 最小覆盖为准；它没有包含原厂真值树里的全部外设（对比 `lyw-OS/boards/ai-733/truth/rk3588-ai-733-fnos-hardware-truth.dts`）。以下节点需从真值 DTS / 原厂 DTS 恢复并验证。

### 6. 音频（ES8388 / ES8328 + I2S + sound）
- 现状：内核已打开 `SND_SOC_ES8328=m`、`SND_SOC_ES8328_I2C=m`，但新 DTS 没有 audio codec / I2S / sound 节点（真值 DTS 有 `es8388`、`sound`、`i2s`）。
- 参考：[linyueweia/lyw-fn](https://github.com/linyueweia/lyw-fn) 的 6.18 实机 DTS 已补回 ES8388：`i2c7@11` + `simple-audio-card` 绑定 `i2s0_8ch`，主线 `es8328` 驱动匹配 `everest,es8388`/`everest,es8328`，四路 supply 取 RK806 `bd_pldo_reg2/reg4`；可作为本仓库补齐节点的直接蓝本。
- 待做：按 `lyw-fn` 与真值 DTS 恢复 codec/I2S/sound 节点、GPIO/供电/时钟；确认实际 codec 是 ES8388 还是 ES8328 兼容；`alsa-utils` 测试播放/录音。
- 验收：`aplay -l` 出现声卡；耳机/喇叭播放正常；录音通路可用。

### 7. CAN
- 现状：新 DTS 无 CAN 节点；原厂/真值 DTS 有相关节点；内核 `CONFIG_CAN` 等已打开。
- 待做：恢复 `can0/can1` 节点、收发器供电/引脚；`ip link set can0 up type can bitrate ...` 回环/对端测试。
- 验收：`ip -d link` 出现 CAN 接口，能收发帧。

### 8. HDMI RX / 视频采集
- 现状：内核已打开 `VIDEO_ROCKCHIP_HDMIRX=y`，但新 DTS 无 HDMI IN 节点（真值 DTS 有 `hdmirx` 相关节点）。
- 待做：恢复 HDMI RX 节点/供电/中断；用 `v4l2-ctl`/抓帧验证输入。
- 验收：HDMI IN 接入信号后出现视频节点并可取流。

### 9. 摄像头（GC2053 / GC2093 + ISP）
- 现状：`CONFIG_VIDEO_GC2053=m`、`GC2093=m` 已编译；新 DTS 无摄像头节点；原厂 `rkaiq`/ISP 用户态库未打。
- 待做：补 MIPI CSI/供电/复位/时钟节点；确认实际接的是 GC2053 还是 GC2093；接入 Rockchip `rkaiq`/ISP 用户态库并测试 3A。
- 验收：`media-ctl`/`v4l2-ctl` 能看到 sensor 并抓到图，画质/曝光正常。

### 10. 显示/HDMI 输出
- 现状：已在 6.12 适配 `hdptxphy0/1`（替换 6.1 的 `hdptxphy_hdmi0/1`）和 `hdmi1 enable-gpios=GPIO3_PC7`；未上电验证。
- 待做：确认 `/dev/dri/card0`、VOP/DP 路由、EDID、HDMI 音频；必要时验证 HDMI IN 与 HDMI OUT 共存。
- 验收：HDMI 显示器有画面并支持目标分辨率/刷新率。

### 11. 其它外设复核
- SATA0、USB2/USB3 host、UART0/3/7、RTC（PCF8563）、PWM 风扇、LED 均已在 DTS/配置中出现，但需实机逐项确认。
- 特别是：
  - 风扇：`pwm-fan` + PWM1 m1 + `pinctrl-names="active"`（vendor 6.1 线；`lyw-fn` 6.18 改为 `"default"` + 用户态 `pwm-fancontrol.service`，6.12 需实测确认）+ 温控 16/22/28/34/42℃；
  - RTC/时钟：`pcf8563@51` 在 i2c6，给 AP6398S 提供 32.768 kHz LPO；
  - LED：绿灯 `LIGHT_BOARD_BLUE` heartbeat、红灯 `LIGHT_BOARD_YELLOW` off。

## P2：闭源用户态组件（内核驱动已在，用户态未打）

### 12. libmali（Mali GPU 用户态）
- 现状：内核 `MALI_BIFROST=y` / `MALI_CSF_SUPPORT=y`；rootfs 有 Mesa 基础包，但没有确认能接管 vendor 6.12 的 Mali。
- 待做：从原厂 rootfs 或 Rockchip SDK 获取匹配的 `libmali`（arch10.8 等），按 6.12/vendor GPU 驱动 ABI 集成；验证 EGL/GLES/Vulkan、Wayland niri/DMS、Xorg。
- 验收：`eglinfo`/`glmark2-es2` 显示 GPU 加速而非 llvmpipe；桌面无软件渲染卡顿。

### 13. RKNN Runtime（NPU 用户态）
- 现状：内核 `CONFIG_ROCKCHIP_RKNPU=y`；无 `librknnrt.so` / rknn_server。当前 DTS 为 `rknpu` + `rknpu_mmu`（`rknpu-supply`），`lyw-fn` 6.18 DTS 使用三核聚合节点（`pc/cna/core` 三段 reg + 三中断，分核 `fdac`/`fdad` disabled）并设置 `core_mask = NPU_CORE_ALL`；本仓库需按 6.12 驱动确认是否补 `core_mask`。
- 待做：获取 Rockchip RKNN Toolkit2 / runtime（匹配 6.12 vendor 内核 ABI），部署模型测试 NPU 推理；确认 NPU 频率/电源域。
- 验收：RKNN demo 成功推理，`/sys/kernel/debug/rknpu` 或性能统计显示 NPU 工作。

### 14. MPP / FFmpeg rkmpp / GStreamer 插件
- 现状：内核 MPP/RKVDEC/RKVENC 已启，但 rootfs 缺 `librockchip_mpp`、ffmpeg rkmpp 绑定、GStreamer rockchip 插件。
- 待做：集成 Rockchip MPP 用户态；验证 H.264/H.265 硬件解码/编码；配置 Jellyfin/FFmpeg 或 GStreamer 使用硬件通路。
- 验收：`ffmpeg -hwaccel`/GStreamer 确认使用 `rkmpp`，CPU 占用明显下降。

### 15. 摄像头 ISP/3A 用户态（RKAIQ）与 librga
- 现状：内核 ISP/RGA 已配置；缺 RKAIQ、librga 及 3A 配置文件。
- 待做：从 Rockchip SDK/原厂 rootfs 提取匹配库；摄像头测试分辨率、曝光、白平衡、图层/2D 加速。
- 验收：摄像头出图稳定，ISP 3A 生效，RGA 2D 操作可用。

## 快速验收命令（上板后）

```bash
uname -a
lsblk
dmesg | grep -Ei 'pcie|r8169|brcm|mcu|innohi|pwm|led|rtc|es8328|es8388|can|hdmi|v4l2|npu|mali'
ip -br link
ethtool -P eth0; ethtool -P eth1   # RTL8168h EEPROM 无有效 MAC，输出为空属正常
ip link show eth0; cat /sys/class/net/eth0/addr_assign_type  # 稳定 MAC 走 systemd persistent policy
i2cdetect -y 4
i2cdetect -y 6
cat /sys/class/leds/*/trigger
cat /sys/class/hwmon/*/name
aplay -l
ip -d link show type can
```

## 优先级汇总

| 优先级 | 项目 | 是否阻塞基本使用 |
|---|---|---|
| P0 | 实机启动、看门狗、关机 hook、GPIO 供电、WiFi | 是（服务器/软路由必需） |
| P1 | 音频、CAN、HDMI RX、摄像头、HDMI 输出 | 视项目而定 |
| P2 | libmali、RKNN Runtime、MPP、RKAIQ/librga | 桌面/视频/AI 项目需要；纯路由不需要 |
