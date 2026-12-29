# patches/ 说明

针对 Rockchip `develop-6.12`（6.12.69）内核的私有驱动补丁：

| 补丁 | 作用 |
|---|---|
| `0001-gpio-innohi.patch` | 新增 `drivers/gpio/gpio-innohi.c`，并在 `drivers/gpio/Makefile` 中 `obj-y += gpio-innohi.o` |
| `0002-mcu-s105.patch` | 新增 `drivers/misc/mcu_s105.c`，并在 `drivers/misc/Makefile` 中 `obj-y += mcu_s105.o` |

在内核源码根目录执行：

```bash
patch -p1 < ../patches/0001-gpio-innohi.patch
patch -p1 < ../patches/0002-mcu-s105.patch
```

驱动源码副本也放在 `drivers/` 下方便阅读；两处内容应保持一致。

注意：`gpio-innohi` 只做原厂 DTB 默认电平/复位初始化；`mcu_s105` 只实现 i2c 关机帧，看门狗喂狗尚未实现。详见 `docs/KERNEL.md`、`docs/STATUS.md`。
