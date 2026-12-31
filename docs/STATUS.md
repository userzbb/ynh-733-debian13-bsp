# 当前状态与待办

更新时间：2026-12-31

## 已完成

- [x] 克隆 [linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS) 到工作区根目录 `./lyw-OS`（commit `477ba0c`，已加入 `.gitignore`）
- [x] 读取 `lyw-OS/boards/ai-733`：AI733 硬件真值 DTB/DTS（fnOS 6.18.18）、板级 DTS 源码、原理/引脚事实、MCU 关机 hook
- [x] 明确旧 `ai/vendor/dts/boot-fdt.dtb` 的缺陷：PCIe 缺 `config` reg 段会 Oops；含 `rk3588-linux.dtsi` 的 `fiq-debugger`/`dmc` 会静默启动
- [x] 将 `lyw-OS` AI733 DTS 适配到 vendor 6.12.69（`hdptxphy0/1` 标签、使能、公共 dtsi），生成 `configs/dts/`
- [x] 用新 DTS 编译 DTB（279 KB），`fdtget` 校验通过：uart2、stdout-path、无 fiq、dmc disabled、两个 PCIe `reg-names` 含 `config`、LED/fan/gpio-innohi okay
- [x] 补充原厂外设所需配置并重新编译 `Image/modules`：`SENSORS_PWM_FAN=y`、`RTC_DRV_PCF8563=y`、`R8169=m`、`LEDS_TRIGGERS=y`、`LEDS_TRIGGER_HEARTBEAT=y`
- [x] 重新打包唯一镜像：`ai733-debian13-vendor6.12.69.img.gz`（357 MB，SHA256 见 README）
- [x] 安装 MCU 用户态 shutdown hook（`configs/ai733-mcu-poweroff.sh` → `/usr/lib/systemd/system-shutdown/ai733-mcu-poweroff`）
- [x] 删除旧 mainline 6.18.48 镜像/配置/脚本，以及 VM 中旧 rootfs/旧 6.1 源码/旧镜像和过期产物
- [x] 删除 `upstream-refs/` 参考快照；文档改为上游仓库链接，不再复制第三方源码
- [x] 本地镜像/产物 SHA256 重新生成并校验：`.img` 解压哈希 `e4ef…`，`.img.gz` 哈希 `3d3e…`
- [x] 文档全部更新为新的 [linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS)/6.12 事实与唯一镜像
- [x] 梳理全部 [linyueweia](https://github.com/linyueweia?tab=repositories) AI-733 相关仓库并写入 [docs/SOURCES.md](SOURCES.md)：`lyw-OS`、`lyw-fn`、`lyw-rkdev-boards`、`lyw-rkweb`、`fnnas-base-images`；确认所有仓库均无 `gpio-innohi`/`mcu_s105`/`misc_power_en` 驱动源码
- [x] 从 [linyueweia/lyw-fn](https://github.com/linyueweia/lyw-fn) 补充可借鉴项：ES8388 音频节点、NPU `core_mask`、6.18 风扇 `pinctrl-names="default"` 与用户态调速差异；从 [lyw-OS](https://github.com/linyueweia/lyw-OS) 修正 MAC 事实（EEPROM 无有效 MAC，systemd persistent MAC 稳定）

## 未验证（需实机）

- [ ] 本仓库 6.12.69 + 新 DTS 镜像在 AI733 上电启动、串口日志
- [ ] DTB 与 6.12 vendor 驱动 binding 兼容性（尤其是 PWM `"active"`、HDMI/PHY、PCIe、r8169）
- [ ] 两个 RTL8168h 网口枚举、MAC 稳定（`r8169`，不应使用 `r8168`）
- [ ] 7 个 gpio-hog 与旧 `gpio-innohi` 静态驱动是否重复/冲突；电源轨是否正常
- [ ] i2c4 m3 上能扫到 MCU `0x40`，关机 hook 是否真正断电；reboot 是否正常重启
- [ ] 风扇：`pwmchip0` / `hwmon` / 温控曲线 16/22/28/34/42℃
- [ ] LED：绿灯 heartbeat、红灯 off
- [ ] WiFi（AP6398S/brcmfmac）、蓝牙、SATA、HDMI 输出、音频、摄像头、GPU、NPU
- [ ] 对照 `lyw-fn` 的 6.18 DTS：本仓库当前 DTS 缺 ES8388 音频节点与 `core_mask = NPU_CORE_ALL`，需按 6.12 驱动补齐并验证

## 当前缺口

| 缺口 | 影响 | 计划 |
|---|---|---|
| 实机 6.12 验证 | 当前最大未知项 | 插 SD/串口启动，按 `docs/FLASHING.md` 记录 dmesg/串口 |
| 原厂 `misc_power_en/mcu` 看门狗协议 | 无法喂狗；若 MCU 默认启用看门狗会 60 s 断电 | 从原厂 boot/modules 反汇编或实机抓 i2c；用户态 hook 先保关机 |
| `fw_bcmdhd.bin` 等 bcmdhd 固件 | 只能用 brcmfmac；AP 模式/吞吐未知 | 从原厂 rootfs 提取 / 向厂商索取 |
| `libmali`、RKNN Runtime、MPP/RKAIQ 用户态 | GPU/NPU/摄像头体验不完整 | 从原厂 rootfs 提取或 Rockchip SDK 获取 |
| 原厂内核/模块 | 私有驱动实现确认 | 卖家提供原厂备份或 boot 分区/`/lib/modules` |
| ES8388 音频 / NPU `core_mask` | 当前 6.12 DTS 还没有 `lyw-fn` 那两项 | 以 [lyw-fn](https://github.com/linyueweia/lyw-fn) 的 6.18 实机 DTS 为蓝本，按 6.12 驱动移植 |

## 下一步

1. 接板/串口，先刷当前唯一镜像到 SD（不动 eMMC），按 `docs/FLASHING.md` 收集启动日志。
2. 若串口无输出/挂根：按 `docs/HARDWARE.md` 的启动链和 DTB 校验项排查；必要时退回 vendor 6.1 对照。
3. 逐项验收网口、MCU 关机/重启、风扇、LED、WiFi、HDMI。
4. 再做看门狗喂狗、bcmdhd/libmali/RKNN/MPP 用户态补齐；完整清单见 [docs/DRIVER-TODO.md](DRIVER-TODO.md)。
