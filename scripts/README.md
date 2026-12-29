# scripts/ 说明

脚本路径统一由 `common.sh` 管理，默认构建根目录为 `/home/miku/ai733-build`；迁移构建机时**只改 `common.sh` 里的 `BUILD_DIR` 一处**，或直接用环境变量覆盖：

```bash
BUILD_DIR=/opt/ai733-build ./scripts/make-image-v612.sh
```

`common.sh` 中的变量：

| 变量 | 默认值 | 用途 |
|---|---|---|
| `BUILD_DIR` | `/home/miku/ai733-build` | 构建根目录（唯一需要改的路径） |
| `ROOTFS2` | `$BUILD_DIR/rootfs2` | 主线 6.18.48 rootfs |
| `ROOTFS3` | `$BUILD_DIR/rootfs3` | vendor 6.12.69 rootfs |
| `VENDOR612_DIR` | `$BUILD_DIR/vendor-6.12` | Rockchip 6.12 内核源码树 |
| `PARTS_DIR` | `$BUILD_DIR/parts` | loader/env/recovery 启动片段 |
| `BOARD_DIR` | `$BUILD_DIR/board` | 原厂 DTB 等板级文件 |
| `PATCH_DIR` | `$BUILD_DIR/patches` | 私有驱动补丁目录 |

| 脚本 | 用途 |
|---|---|
| `common.sh` | 共享路径变量（被其它脚本 source） |
| `setup-v612.sh` | 在 `rootfs3` chroot 中安装 6.12 镜像所需的固件/Mesa/Wayland 包，并安装 6.12.69 内核模块 |
| `make-image-v612.sh` | 生成 8 GiB GPT 镜像：写入 loader/env/recovery、mkfs rootfs、生成 extlinux、压缩并计算 SHA256（需 root） |
| `make-image-6.18.48.sh` | 旧版主线 6.18.48 镜像打包脚本 |
| `rootfs-apt-6.18.48.sh` | 旧版 Debian 13 rootfs 的 apt 包安装脚本 |

依赖的输入文件（不在本仓库中自动下载）：

- `$VENDOR612_DIR/`：来自 `rockchip-kernel-6.12.tar.gz`，应用 `patches/` 后编译
- `$BOARD_DIR/vendor-boot-fdt.dtb`：原厂 DTB（来自 `ai/vendor/dts/boot-fdt.dtb`）
- `$PARTS_DIR/loader.bin`、`env0.bin`、`env1.bin`、`recovery.ext4`：RKdev AI-733 板包中的启动/恢复片段
- `$ROOTFS3/`：Debian 13 arm64 rootfs（debootstrap + 包安装）
