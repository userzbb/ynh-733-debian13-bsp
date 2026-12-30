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
- `build-output/*.img.gz`：当前唯一镜像（357 MB）
- `venv/`：主机侧 SSH 自动化 Python 环境
- 根目录其它研究 scratch / tarballs（已加入 `.gitignore`）
