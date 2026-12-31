# 构建指南

构建在 Ubuntu 24.04 x86_64 机器上完成。路径变量集中在 `scripts/common.sh`；迁移构建机只需改 `BUILD_DIR` 或覆盖环境变量：

```bash
export BUILD_DIR=/opt/ai733-build
./scripts/make-image-v612.sh
```

文中 `$BUILD_DIR` 指构建根目录（默认 `/home/miku/ai733/build`）。当前只维护一个版本：**Debian 13 + vendor 6.12.69**。

## 1. 主机依赖

```bash
sudo apt update
sudo apt install -y \
  build-essential gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu \
  flex bison bc libssl-dev libelf-dev dwarves kmod device-tree-compiler \
  debootstrap qemu-user-static binfmt-support \
  dosfstools e2fsprogs sgdisk gzip xz-utils zstd curl git python3
```

## 2. 上游源码与输入

```bash
# Rockchip vendor 6.12.69
cd "$BUILD_DIR"
curl -L -o vendor-6.12.tar.gz \
  https://codeload.github.com/rockchip-linux/kernel/tar.gz/refs/heads/develop-6.12
tar xzf vendor-6.12.tar.gz
mv kernel-develop-6.12 vendor-6.12     # 6.12.69
```

启动片段（loader、env0/env1、recovery）来自 RKdev AI-733 板包，放到：

```text
$PARTS_DIR/loader.bin
$PARTS_DIR/env0.bin
$PARTS_DIR/env1.bin
$PARTS_DIR/recovery.ext4
```

参考仓库不保存在本项目中；需要时从上游链接获取（[linyueweia/lyw-rkdev-boards](https://github.com/linyueweia/lyw-rkdev-boards)、[dqsq2e2/RKdev](https://github.com/dqsq2e2/RKdev)）。AI733 最新板级资料见 [linyueweia/lyw-OS](https://github.com/linyueweia/lyw-OS)（本地克隆 `./lyw-OS`，已 gitignore，commit `477ba0c`）。

## 3. 编译内核与 DTB

```bash
cd "$VENDOR612_DIR"
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-

make rockchip_linux_defconfig

# 私有驱动补丁（$PATCH_DIR 默认 $BUILD_DIR/patches）
patch -p1 < "$PATCH_DIR/0001-gpio-innohi.patch"
patch -p1 < "$PATCH_DIR/0002-mcu-s105.patch"

# 配置（最终配置保存为 configs/config-6.12.69）
scripts/config --disable BCMDHD --module BRCMFMAC --enable BRCMFMAC_SDIO
scripts/config --disable MALI_MIDGARD --enable MALI_BIFROST
scripts/config --enable MALI_CSF_SUPPORT --set-str MALI_PLATFORM_NAME rk
scripts/config --module VIDEO_GC2053 --module VIDEO_GC2093
scripts/config --module SND_SOC_ES8328 --module SND_SOC_ES8328_I2C
scripts/config --enable TOUCHSCREEN_GOODIX
make olddefconfig

make -j16 Image modules
```

### 板级 DTS（当前版本已从旧 `ai` DTB 迁移）

`configs/dts/` 放着基于 `lyw-OS/boards/ai-733/dts/rk3588-ai-733.dts` 且已适配 vendor 6.12 的三件套：

```text
configs/dts/rk3588-ai-733.dts
configs/dts/rk3588-media-drm.dtsi
configs/dts/rk3588-hdmi-display.dtsi
```

复制进内核源码并编译：

```bash
DTS_DIR="$VENDOR612_DIR/arch/arm64/boot/dts/rockchip"
cp configs/dts/rk3588-ai-733.dts configs/dts/rk3588-media-drm.dtsi \
   configs/dts/rk3588-hdmi-display.dtsi "$DTS_DIR"/
grep -q 'rk3588-ai-733.dtb' "$DTS_DIR/Makefile" || \
  echo 'dtb-$(CONFIG_ARCH_ROCKCHIP) += rk3588-ai-733.dtb' >> "$DTS_DIR/Makefile"

cd "$VENDOR612_DIR"
make -j16 rockchip/rk3588-ai-733.dtb
install -m 0644 arch/arm64/boot/dts/rockchip/rk3588-ai-733.dtb \
  "$BOARD_DIR/vendor-boot-fdt.dtb"
```

说明：

- **不要再用 `ai/vendor/dts/boot-fdt.dtb`**：那是 11719 行反编译树，PCIe 节点缺 `config` reg 段，实机会 Oops；且它带入 `rk3588-linux.dtsi` 的 `fiq-debugger`/`dmc` 等节点导致串口静默。
- `lyw-OS` 原 DTS 针对 vendor 6.1；适配到 6.12 时，`rk3588-hdmi-display.dtsi` 的 `hdptxphy_hdmi0/1` 改为 6.12 的 `hdptxphy0/1`，板级 DTS 中对应的 `hdptxphy0/1` 设为 `okay`。
- 编译后应校验：

```bash
DTB="$BOARD_DIR/vendor-boot-fdt.dtb"
fdtget -t s "$DTB" /serial@feb50000 status          # okay
fdtget -t s "$DTB" /chosen stdout-path              # serial2:1500000n8
fdtget -t s "$DTB" /fiq-debugger status 2>&1         # FDT_ERR_NOTFOUND
fdtget -t s "$DTB" /dmc status                       # disabled
for p in /pcie@fe170000 /pcie@fe180000; do
  fdtget -t s "$DTB" "$p" status                    # okay
  fdtget -t s "$DTB" "$p" reg-names                 # 含 config
done
fdtget -t s "$DTB" /pwm-fan status                   # okay
```

## 4. Debian 13 rootfs

rootfs 目录 `$ROOTFS`（默认 `$BUILD_DIR/rootfs3`）由 debootstrap 生成，再用 `scripts/rootfs-apt.sh` 安装基础包；`scripts/setup-v612.sh` 追加：

```bash
sudo -E bash scripts/setup-v612.sh
```

`setup-v612.sh` 会：

1. chroot apt 安装 `firmware-misc-nonfree`（Mali CSF 固件）、`i2c-tools`、`bluez`、`alsa-utils`、`mesa-utils`、Mesa/EGL/GLES/Vulkan、Wayland 工具；
2. 执行 `make INSTALL_MOD_PATH="$ROOTFS" INSTALL_MOD_STRIP=1 modules_install`；
3. 卸载 chroot 挂载点。

把构建产物放进 rootfs：

```bash
cp "$VENDOR612_DIR/arch/arm64/boot/Image" "$ROOTFS/boot/Image"
cp "$VENDOR612_DIR/.config"               "$ROOTFS/boot/config-6.12.69"
cp "$BOARD_DIR/vendor-boot-fdt.dtb"       "$ROOTFS/boot/vendor-boot-fdt.dtb"
cp "$BOARD_DIR/vendor-boot-fdt.dtb"       "$ROOTFS/boot/rk3588-ai-733.dtb"
install -D -m 0755 configs/ai733-mcu-poweroff.sh \
  "$ROOTFS/usr/lib/systemd/system-shutdown/ai733-mcu-poweroff"
```

rootfs 里已有 WiFi/regulatory 固件（`fw/`）以及 Debian `firmware-brcm80211` 的 `brcmfmac*` 固件。

## 5. 打包 8 GiB 镜像

```bash
sudo BUILD_DIR="$BUILD_DIR" bash scripts/make-image-v612.sh
```

脚本会：

- 生成 `PARTUUID` 与 `/etc/fstab`、`/etc/extlinux/extlinux.conf`；
- 安装 MCU shutdown hook（若 `configs/ai733-mcu-poweroff.sh` 存在）；
- 创建 8 GiB GPT 镜像：p1 `AI_733_REC`（32 MiB 起 224 MiB）、p2 `AI_733_SYS`（256 MiB 起 7.7 GiB）；
- 写入 loader（0x8000）、env0（0x1000000）、env1（0x1020000）、recovery（32 MiB）；
- `mkfs.ext4 -d` 生成 rootfs 并写入，`e2fsck -fn` 校验；
- 生成 `.img.sha256`，`gzip -1` 压缩并生成 `.img.gz.sha256`。

当前产物：`build-output/ai733-debian13-vendor6.12.69.img.gz`，357 MB / 解压 8 GiB，SHA256 见根目录 README。

> 重新打包后请把 `partuuid-v612.txt` 和 `extlinux.conf` 样例一并更新到 `configs/`；旧版 6.18 脚本与产物已删除，不再维护。
