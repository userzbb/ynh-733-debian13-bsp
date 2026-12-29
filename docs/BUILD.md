# 构建指南

构建在 Ubuntu 24.04（x86_64，VM `192.168.159.150`）里完成。所有脚本路径集中定义在 `scripts/common.sh` 的变量里：

```sh
# 默认值（改这一处即可迁移构建机，或直接用环境变量覆盖）
BUILD_DIR=/home/miku/ai733-build
BUILD_DIR=/opt/ai733-build ./scripts/make-image-v612.sh
```

下面用 `$BUILD_DIR` 表示构建根目录（默认 `/home/miku/ai733-build`）；脚本内不再写死用户路径。

## 1. 主机依赖

```bash
sudo apt update
sudo apt install -y \
  build-essential gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
  flex bison bc libssl-dev libelf-dev dwarves kmod \
  debootstrap qemu-user-static binfmt-support \
  dosfstools e2fsprogs sgdisk gzip xz-utils zstd curl git python3
```

## 2. 上游源码与输入

```bash
# LTS 主线（旧版 6.18.48 镜像用）
# ophub/linux-6.18.y，锁定 commit ce7e47209ac3bbb093d5530e02e593108cab4d3b

# Rockchip vendor 内核
cd "$BUILD_DIR"
curl -L -o vendor-6.12.tar.gz \
  https://codeload.github.com/rockchip-linux/kernel/tar.gz/refs/heads/develop-6.12
tar xzf vendor-6.12.tar.gz
mv kernel-develop-6.12 vendor-6.12     # 6.12.69

curl -L -o vendor-6.1.tar.gz \
  https://codeload.github.com/rockchip-linux/kernel/tar.gz/refs/heads/develop-6.1
tar xzf vendor-6.1.tar.gz              # 6.1.172（回退参考）
```

原厂板级 DTB：从逆向仓库 `ai/vendor/dts/boot-fdt.dtb` 取出的原厂 boot FIT fdt，复制到：

```text
$BOARD_DIR/vendor-boot-fdt.dtb
```

启动片段（loader、env0/env1、recovery）来自 RKdev AI-733 板包，存放为：

```text
$PARTS_DIR/loader.bin
$PARTS_DIR/env0.bin
$PARTS_DIR/env1.bin
$PARTS_DIR/recovery.ext4
```

## 3. 编译 vendor 6.12.69 内核

```bash
cd "$VENDOR612_DIR"        # 默认 $BUILD_DIR/vendor-6.12
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-

make rockchip_linux_defconfig

# 私有驱动补丁（$PATCH_DIR 默认 $BUILD_DIR/patches，可用环境变量覆盖）
patch -p1 < "$PATCH_DIR/0001-gpio-innohi.patch"
patch -p1 < "$PATCH_DIR/0002-mcu-s105.patch"

# 关键配置调整（最终配置保存在 configs/config-6.12.69）
scripts/config --disable BCMDHD --module BRCMFMAC --enable BRCMFMAC_SDIO
scripts/config --disable MALI_MIDGARD --enable MALI_BIFROST
scripts/config --enable MALI_CSF_SUPPORT --set-str MALI_PLATFORM_NAME rk
scripts/config --module VIDEO_GC2053 --module VIDEO_GC2093
scripts/config --module SND_SOC_ES8328 --module SND_SOC_ES8328_I2C
scripts/config --enable TOUCHSCREEN_GOODIX
make olddefconfig

make -j16 Image modules
```

构建结果：

- `arch/arm64/boot/Image`：约 43 MB，ARM64 Linux 6.12.69
- `modules/`：169 个模块（含 `brcmfmac.ko`、`gc2053.ko`、`gc2093.ko`、`snd-soc-es8328*.ko` 等）
- 内建驱动：`gpio-innohi`、`mcu_s105`、RKNPU、Mali Bifrost、Goodix 等

> 6.12 kernel 需要 checkout 出来的最终 `.config` 与 `configs/config-6.12.69` 保持一致；`scripts/config` 的部分选项依赖其它选项，改完必须 `make olddefconfig`。

## 4. Debian 13 rootfs

rootfs 由 debootstrap 构建（Debian 13 trixie arm64），基础依赖见 `scripts/rootfs-apt-6.18.48.sh`；6.12 镜像在其之上追加：

```bash
scripts/setup-v612.sh
```

该脚本会：

1. 在 `$ROOTFS3` chroot 内安装：`firmware-misc-nonfree`（Mali `mali_csffw.bin`）、`i2c-tools`、`bluez`、`alsa-utils`、`mesa-utils`、`libgl1-mesa-dri`、`libegl1`、`libgles2`、`mesa-vulkan-drivers`、`wayland-utils`；
2. 清理旧模块后执行 `make INSTALL_MOD_PATH="$ROOTFS3" INSTALL_MOD_STRIP=1 modules_install`；
3. 卸载 chroot 挂载点。

rootfs 还需要手动放入：

```bash
cp "$VENDOR612_DIR/arch/arm64/boot/Image" "$ROOTFS3/boot/Image"
cp "$VENDOR612_DIR/.config"               "$ROOTFS3/boot/config-6.12.69"
cp "$BOARD_DIR/vendor-boot-fdt.dtb"       "$ROOTFS3/boot/vendor-boot-fdt.dtb"
```

rootfs 里已有 WiFi/regulatory 固件（`fw/` 内容），以及 Debian `firmware-brcm80211` 包自带的 `brcmfmac43455-sdio*`。

## 5. 打包 8 GiB 磁盘镜像

```bash
# 在 VM 里用 root（mkfs.ext4 -d 需要读取 root-owned 文件）
sudo BUILD_DIR="$BUILD_DIR" bash scripts/make-image-v612.sh
```

脚本做这些事：

- 生成 `PARTUUID` 和 extlinux 配置：
  - kernel `/boot/Image`
  - fdt `/boot/vendor-boot-fdt.dtb`
  - 串口 `console=ttyS2,1500000n8 earlycon=uart8250,mmio32,0xfeb50000`
- 创建 8 GiB 镜像，GPT：
  - p1 `AI_733_REC`：sector 65536 起 224 MiB（recovery）
  - p2 `AI_733_SYS`：sector 524288 起 7.7 GiB（rootfs）
- 写入 loader（0x8000）、env0（0x1000000）、env1（0x1020000）、recovery（32 MiB）
- `mkfs.ext4 -d "$ROOTFS3"` 生成 rootfs 分区并写入（偏移 256 MiB）
- `e2fsck -fn` 校验，生成 `.img.sha256`，`gzip -1` 压缩并生成 `.gz.sha256`

产物：`$BUILD_DIR/ai733-debian13-vendor6.12.69.img.gz`（356 MB，解压 8 GiB）。

## 6. 旧版主线 6.18.48 镜像（对照）

- 脚本：`scripts/make-image-6.18.48.sh`、`scripts/rootfs-apt-6.18.48.sh`
- 内核：主线 6.18.48（ophub/linux-6.18.y）
- DTB：`rk3588-ai-733.dtb`（lyw-rkdev-boards 主线化 DTS）
- 仅基础 CLI 系统，无 vendor 驱动；保留用于主线对照/回退。
