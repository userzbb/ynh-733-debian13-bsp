# tools/

AI733 镜像分析辅助脚本（从 VM `/home/miku/ai733/tools/` 同步）：

| 文件 | 用途 |
|---|---|
| `ebk.py` | 从原厂整盘镜像的 boot FIT 提取 kernel / DTB / resource，校验 FIT hash，可选提取 modules 和 firmware |
| `ext4_reader.py` | 纯 Python 的 ext4 只读浏览/提取器，用于直接读取整盘镜像里的 rootfs 分区 |
| `fdt2dts.py` | FDT (DTB) 到 DTS 反编译器，输出格式对齐 `dtc -I dtb -O dts` |
