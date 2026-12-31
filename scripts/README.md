# scripts/ 说明

脚本路径统一由 `common.sh` 管理；迁移构建机时只改 `common.sh` 的 `BUILD_DIR` 一处，或用环境变量覆盖：

```bash
BUILD_DIR=/opt/ai733-build ./scripts/make-image-v612.sh
```

当前只维护 vendor 6.12.69 一个版本。

VM 上的目录布局：

```
/home/miku/ai733/
├── build/   # 构建树：rootfs3、vendor-6.12、parts、board、patches、产物
└── tools/   # 辅助脚本：ebk.py、ext4_reader.py、fdt2dts.py
```

`common.sh` 变量：

| 变量 | 默认值 | 用途 |
|---|---|---|
| `BUILD_DIR` | `/home/miku/ai733/build` | 构建根目录（唯一必须修改的路径） |
| `ROOTFS` | `$BUILD_DIR/rootfs3` | Debian 13 arm64 rootfs |
| `VENDOR612_DIR` | `$BUILD_DIR/vendor-6.12` | Rockchip vendor 6.12.69 内核树 |
| `PARTS_DIR` | `$BUILD_DIR/parts` | loader/env/recovery 启动片段 |
| `BOARD_DIR` | `$BUILD_DIR/board` | 编译后的 `vendor-boot-fdt.dtb` 等板级文件 |
| `PATCH_DIR` | `$BUILD_DIR/patches` | 私有驱动补丁目录 |

| 脚本 | 用途 |
|---|---|
| `common.sh` | 共享路径变量（被其它脚本 source） |
| `rootfs-apt.sh` | Debian 13 rootfs 基础 apt 包安装（chroot 到 `$ROOTFS`） |
| `setup-v612.sh` | 在 `$ROOTFS` chroot 内安装 6.12 所需固件/Mesa/Wayland/i2c-tools，并安装 6.12.69 内核模块 |
| `make-image-v612.sh` | 生成 8 GiB GPT 镜像：写 loader/env/recovery、安装 MCU hook、mkfs rootfs、生成 extlinux、压缩并计算 SHA256（需 root） |

必需输入（不在脚本里自动下载）：

- `$VENDOR612_DIR/`：Rockchip `develop-6.12` 源码树，应用 `patches/` 后编译出 `Image` 和模块
- `$ROOTFS/`：Debian 13 rootfs，内含 `/boot/Image`、`/boot/config-6.12.69`、`/boot/vendor-boot-fdt.dtb`
- `$BOARD_DIR/vendor-boot-fdt.dtb`：由 `configs/dts/` 三件套在 vendor 6.12 下编译（见 `docs/BUILD.md`）
- `$PARTS_DIR/loader.bin`、`env0.bin`、`env1.bin`、`recovery.ext4`：RKdev AI-733 板包启动/恢复片段

旧 mainline 6.18.48 的 `make-image-6.18.48.sh`、`rootfs-apt-6.18.48.sh` 和对应镜像/配置已删除。
