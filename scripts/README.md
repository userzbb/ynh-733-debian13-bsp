# scripts/ 说明

这些脚本最初是在 Ubuntu 24.04 构建机（`192.168.159.150`）的 `/home/miku/ai733-build/` 下执行的，路径写死；在新机器复现时请先建立同名目录或修改路径变量。

| 脚本 | 用途 |
|---|---|
| `setup-v612.sh` | 在 `rootfs3` chroot 中安装 6.12 镜像所需的固件/Mesa/Wayland 包，并安装 6.12.69 内核模块 |
| `make-image-v612.sh` | 生成 8 GiB GPT 镜像：写入 loader/env/recovery、mkfs rootfs、生成 extlinux、压缩并计算 SHA256（需 root） |
| `make-image-6.18.48.sh` | 旧版主线 6.18.48 镜像打包脚本 |
| `rootfs-apt-6.18.48.sh` | 旧版 Debian 13 rootfs 的 apt 包安装脚本 |

依赖的输入文件（不在本仓库中自动下载）：

- `kernel-develop-6.12/`：来自 `rockchip-kernel-6.12.tar.gz`，应用 `patches/` 后编译
- `board/vendor-boot-fdt.dtb`：原厂 DTB（来自 `ai/vendor/dts/boot-fdt.dtb`）
- `parts/loader.bin`、`env0.bin`、`env1.bin`、`recovery.ext4`：RKdev AI-733 板包中的启动/恢复片段
- `rootfs3/`：Debian 13 arm64 rootfs（debootstrap + 包安装）
