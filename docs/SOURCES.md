# 上游与参考资料

## 原厂逆向/硬件事实

- [linyueweia/ai](https://github.com/linyueweia/ai)（commit `b790f19`）
  - 原厂 Debian 11 备份、原厂 Android 12、Armbian 26.11.3、fnOS v1.1.31 四条固件线的提取产物
  - 本仓库不包含 `ai/`（用户要求排除）；硬件事实与私有驱动线索均来自该仓库
- [ai issue #1](https://github.com/linyueweia/ai/issues/1)：询问 kernel/modules/firmware 提取脚本与私有驱动逆向状态
- [ai PR #2](https://github.com/linyueweia/ai/pull/2)：`tools/extract-boot-kernel.py`（从用户自己的原厂镜像提取 boot FIT kernel/DTB/modules/firmware）
- 厂商资料：深圳音诺恒科技有限公司 `http://www.innohi.com.cn/`（YNH-733/AI-733 产品页、AI_733 规格 PDF）

## 内核与板包

| 项目 | 地址 | 版本/提交 |
|---|---|---|
| Rockchip vendor 内核 | https://github.com/rockchip-linux/kernel `develop-6.12` | 6.12.69 |
| Rockchip vendor 内核 | https://github.com/rockchip-linux/kernel `develop-6.1` | 6.1.172 |
| 主线板包 | https://github.com/linyueweia/lyw-rkdev-boards | `8c154be` |
| RKdev 恢复系统 | https://github.com/dqsq2e2/RKdev | `7be810c` |
| 主线 6.18.y | https://github.com/ophub/linux-6.18.y | commit `ce7e47209ac3bbb093d5530e02e593108cab4d3b` |
| Orange Pi 5 系列参考资料（对比用） | https://tcp.info/posts/2025-03/orangepi-5-family | 2025-03 官方零售价表 |

## `upstream-refs/` 快照

本仓库包含以下上游参考快照（已去掉嵌套 `.git`，原始来源/commit 见上表）：

- `upstream-refs/lyw-rkdev-boards/`、`upstream-refs/lyw-rkdev-boards_repo/`
- `upstream-refs/RKdev/`、`upstream-refs/RKdev_repo/`

`upstream-refs/ai-733-v1-emmc-12.24-r3.zip` 是早期未完整下载的发布包（26.5 MB，zip 结构不完整，`unzip` 报错），已加入 `.gitignore`，不应作为构建输入。

## 本地保留、不纳入 git 的大文件

- `ai/`：原厂逆向仓库（47 MB）
- `build-output/*.img.gz`：构建产物（356 MB / 421 MB）
- `rockchip-kernel-6.1.tar.gz`、`rockchip-kernel-6.12.tar.gz`、`linux-6.18.71*.tar.gz`
- `venv/`：主机侧 SSH 自动化 Python 环境
