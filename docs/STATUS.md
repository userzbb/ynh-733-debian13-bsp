# 当前状态与待办

更新时间：2026-12-30

## 已完成

- [x] 克隆并分析 `linyueweia/ai` 原厂逆向资料（独立仓库，不纳入本仓库）
- [x] 下载 Rockchip `develop-6.1`（6.1.172）、`develop-6.12`（6.12.69）源码
- [x] 主线 6.18.48 Debian 13 CLI 镜像构建（旧版对照）
- [x] 6.12.69 vendor 内核编译（含 RKNPU/MPP/HDMI RX/Mali Bifrost/GC2053/GC2093/ES8328/Goodix）
- [x] 自写并编入 `gpio-innohi`（15 路 GPIO 默认电平）与 `mcu_s105`（i2c 关机帧）
- [x] Debian 13 rootfs + Mali 固件 + Mesa/Wayland 基础包 + modules 安装
- [x] 8 GiB GPT 镜像打包，`e2fsck -fn` 通过，SHA256 生成
- [x] 在 `ai` 提交 issue #1、PR #2（boot FIT kernel 提取脚本）

## 未验证（需实机）

- [ ] 6.12.69 镜像在 AI733 上启动、extlinux 加载、串口日志
- [ ] 原厂 DTB 与 6.12 vendor 驱动的 binding 兼容性
- [ ] `gpio-innohi` 是否完整复刻原厂电源/复位行为
- [ ] `mcu_s105` 关机帧是否真正断电；MCU 看门狗是否默认启用（若自动启用需尽快实现喂狗）
- [ ] 双千兆、WiFi/BT、SATA、HDMI IN、音频、摄像头、GPU、NPU 逐项测试
- [ ] 桌面/Wayland（niri+DMS 或 XFCE）在 Mali Bifrost 上的体验

## 当前缺口

| 缺口 | 影响 | 计划 |
|---|---|---|
| `misc_power_en/mcu` 看门狗协议 | 无法喂狗/无法使用原厂 `mcuDaemon.sh`；若 MCU 默认开启看门狗会 60 s 断电 | 从原厂 boot FIT 内核/模块反汇编，或实机抓 i2c/GPIO 后实现 |
| `fw_bcmdhd.bin` 等 bcmdhd 固件 | 只能用 mainline `brcmfmac`，AP 模式/吞吐未知 | 从原厂 rootfs `/vendor/etc/firmware` 提取，或向厂商索取 |
| `libmali`、RKNN Runtime、MPP/rkaiq 用户态库 | GPU 加速/NPU 推理/摄像头 ISP 可能不完整 | 从原厂 rootfs 提取或 Rockchip 官方 SDK 获取后集成 |
| 原厂内核二进制/模块 | 无法确认私有驱动是 built-in 还是 `.ko`、无法反汇编验证 | 请卖家提供原厂备份或 boot 分区 + `/lib/modules` + firmware（只需几百 MB～2 GB） |
| 实机启动验证 | 目前所有镜像未上电 | 接板/串口后按 `docs/FLASHING.md` 记录日志 |

## 下一步

1. 拿到原厂 eMMC 的关键文件：
   - boot 分区（~64 MiB，FIT 含 39 MB 内核）
   - `/lib/modules/$(uname -r)`、`/lib/firmware`、`/vendor`
   - `uname -a`、`/proc/config.gz`（若有）
2. 用 PR #2 的脚本或手工 `dumpimage` 提取原厂内核，同时与开源 6.1.172 二进制对比，定位 `misc_power_en` 喂狗实现。
3. 实机接串口，先测 6.12.69 镜像；若启动失败，用原厂 6.1.172 内核/DTB 对照排查。
4. 补 bcmdhd 固件/用户态库，逐项验收。
5. 关注 `ai` issue #1 / PR #2 回复。
