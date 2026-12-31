# 上游与参考资料

## 当前主要参考：lyw-OS

- 仓库：[linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS)，本地克隆在 **`./lyw-OS`**（工作区根目录，已 `.gitignore`）
- 当前提交：`477ba0c`（2026-12-30）
- 关键内容：
  - `boards/ai-733/board.toml`：AI733 唯一事实源（网口、无线、分区、LED、风扇、MCU、DTS）
  - `boards/ai-733/dts/rk3588-ai-733.dts`：vendor 6.1 源码形态板级 DTS（`#include rk3588.dtsi`，不 include `rk3588-linux.dtsi`）
  - `boards/ai-733/truth/`：fnOS 6.18.18 实机提取真值 DTB/DTS、SHA256、来源说明
  - `boards/ai-733/assets/ai733-mcu-poweroff`：用户态 MCU 断电 hook（Python；本仓库改为 shell 版以适配无 python3 的 rootfs）
  - `docs/`、`tools/`：DTS/DTB 校验、启动静默排查、板级契约
- 该仓库记录的实机状态（iNextOS/vendor 6.1）：AI733 已实机验收；MCU 关机修复 2026-12-19、风扇修复 2026-12-27。注意：**不是本仓库 6.12 镜像的实机结论**。
- 该仓库弃用旧 `linyueweia/ai` 的 `boot-fdt.dtb`（11719 行反编译树，PCIe 缺 `config` reg 段会 Oops），并说明 `ai-ff`/`ai-ii` 已不可访问（GitHub 404）。

## AI-733 相关仓库梳理（2026-12-31）

| 仓库 | 对本项目的用途 | 关键结论 |
|---|---|---|
| [linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS) | vendor 6.1 / iNextOS 板级事实与 DTS 来源 | `board.toml` 定义网口、WiFi、LED、风扇、MCU 关机；`pwm1` 在 vendor 6.1 要求 `pinctrl-names = "active"` |
| [linyueweia/lyw-fn](https://github.com/linyueweia/lyw-fn) | 6.18 主线/fnOS 板级参考（实机已启动） | 有 ES8388 模拟音频、NPU `core_mask`、6.18 的 `pwm1` 使用 `"default"`、fnOS 用户态风扇/LED 方案；DTS 真值来自 6.18.18 |
| [linyueweia/lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards) | RKdev 板包与启动链输入 | `boards/ai-733/v1` 固定 DDR v1.18、BL31 v1.48、U-Boot overlay、rootfs init、`linux-brcmfmac.patch`；本仓库镜像的 loader/env/recovery 来源 |
| [linyueweia/lyw-rkweb](https://github.com/linyueweia/lyw-rkweb) | U-Boot 内置 Web 刷机参考 | `board/rk3588/ai-733` 记录 DDR 必须 v1.18、eMMC/SDIO、双 RTL8168h、控制台 uart2 1500000；当前不用于镜像构建 |
| [linyueweia/fnnas-base-images](https://github.com/linyueweia/fnnas-base-images) | fnOS 通用 arm64 基镜像 | 当前内核 `6.18.18.c1145-trim`；是 `lyw-fn` 的基镜像，不是 AI733 专属 |
| [linyueweia/ai](https://github.com/linyueweia/ai) | 原厂固件提取与早期硬件事实 | 只有 DTB/DTS、U-Boot/FIT、MCU 脚本，没有内核 Image、私有驱动或闭源用户态库 |
| [linyueweia/ai-ff](https://github.com/linyueweia/ai-ff) / [linyueweia/ai-ii](https://github.com/linyueweia/ai-ii) | 历史真值来源（已被引用） | 当前 GitHub 404，已删库；不要作为可复现输入 |

非 AI-733 仓库（仅供排除）：[lyw](https://github.com/linyueweia/lyw)（T68M/iStoreOS）、[lyw-ki](https://github.com/linyueweia/lyw-ki)（KICKPI K1/RK3568）、[GG-DTB](https://github.com/linyueweia/GG-DTB)（GG A588）、[zysj](https://github.com/linyueweia/zysj)（ZYSJ2288A）、[TM-android14](https://github.com/linyueweia/TM-android14)（LYT T68M/RK3568）。

所有相关仓库目前都**没有** `gpio-innohi` / `mcu_s105` / `misc_power_en` 的驱动源码；MCU 关机统一采用用户态 I2C 帧 `01 00 00 00 ff 00 00`。其中 `lyw-rkdev-boards/boards/ai-733/v1/linux-brcmfmac.patch` 是本项目 WiFi brcmfmac 的参考输入。

## `configs/dts/` 衍生关系

`configs/dts/` 来自 `lyw-OS` 的 AI733 DTS 三件套，针对 **vendor 6.12.69** 做了最小适配：

- `rk3588-ai-733.dts`：沿用 `lyw-OS/boards/ai-733/dts/rk3588-ai-733.dts` 的硬件事实；`&hdptxphy0/1` 由 disabled 改为 okay，以配合 6.12 HDMI 节点
- `rk3588-hdmi-display.dtsi`：6.12 没有 `hdptxphy_hdmi0/1` 标签，改为 `&hdptxphy0/1`
- `rk3588-media-drm.dtsi`：沿用 lyw-OS 公共媒体/显示路由层

## 原厂逆向/硬件事实

- [linyueweia/ai](https://github.com/linyueweia/ai)（本地 `./ai`，commit `b790f19`，不纳入本仓库）
  - 原厂 Debian 11 备份、原厂 Android 12、Armbian 26.11.3、fnOS v1.1.31 的四条线提取产物
  - 提供旧 `boot-fdt.dtb`、`mcu/`、`meta/HARDWARE-FACTS.md` 等；**其 DTB 已降级为交叉参考，不再作为启动 DTB**
- [linyueweia/ai-ff](https://github.com/linyueweia/ai-ff)：`lyw-OS` 所述实机成败真值来源，目前 public GitHub 404
- [linyueweia/ai-ii](https://github.com/linyueweia/ai-ii)：`lyw-OS` 称已删库；目前 GitHub 404
- 厂商：深圳音诺恒科技有限公司 [innohi.com.cn](http://www.innohi.com.cn/)（YNH-733/AI-733 产品资料）

## 内核与板包

| 项目 | 地址 / 版本 | 本地位置 |
|---|---|---|
| Rockchip vendor 内核 | [rockchip-linux/kernel](https://github.com/rockchip-linux/kernel) `develop-6.12`，6.12.69 | `$BUILD_DIR/vendor-6.12`（VM） |
| Rockchip vendor 内核（回退参考） | [rockchip-linux/kernel](https://github.com/rockchip-linux/kernel) `develop-6.1`，6.1.172 | 已从 VM 清理，可按需重下 |
| 主线板包参考 | [linyueweia/lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards)，commit `8c154be` | 不保存，见链接 |
| RKdev 恢复系统参考 | [dqsq2e2/RKdev](https://github.com/dqsq2e2/RKdev)，commit `7be810c` | 不保存，见链接 |

## 上游参考不留快照

本项目不再复制第三方仓库到 `upstream-refs/`；需要时通过上面的上游链接获取。`lyw-OS` 放在根目录 `./lyw-OS` 并已忽略。

## 本地保留、不纳入 git 的大文件

- `ai/`：原厂逆向仓库（47 MB）
- `lyw-OS/`：iNextOS AI733 参考克隆（16 MB 工作树 + 7 MB .git）
- 其它相关仓库（`lyw-fn`、`lyw-rkweb`、`lyw-rkdev-boards`、`fnnas-base-images`）只通过上面的链接引用，不在本地保留快照
- `build-output/*.img.gz`：当前唯一镜像（357 MB）
- `venv/`：主机侧 SSH 自动化 Python 环境
- 根目录其它研究 scratch / tarballs（已加入 `.gitignore`）
