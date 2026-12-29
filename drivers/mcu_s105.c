// SPDX-License-Identifier: GPL-2.0
#include <linux/i2c.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/pm.h>
#include <linux/delay.h>

static struct i2c_client *mcu_client;

static void mcu_s105_poweroff(void)
{
	static const u8 frame[] = { 0x01, 0x00, 0x00, 0x00, 0xff, 0x00, 0x00 };
	int ret;

	if (mcu_client)
		ret = i2c_master_send(mcu_client, frame, sizeof(frame));
	else
		ret = -ENODEV;
	if (ret < 0)
		pr_warn("mcu_s105 poweroff failed: %d\n", ret);
	mdelay(500);
}

static int mcu_s105_probe(struct i2c_client *client)
{
	struct device *dev = &client->dev;
	u32 val;

	if (of_property_read_bool(dev->of_node, "mcu,system-power-controller")) {
		mcu_client = client;
		pm_power_off = mcu_s105_poweroff;
	}
	if (!of_property_read_u32(dev->of_node, "wdt_timeout", &val))
		dev_info(dev, "wdt_timeout=%u\n", val);
	if (!of_property_read_u32(dev->of_node, "wdt_auto", &val))
		dev_info(dev, "wdt_auto=%u (watchdog feed not implemented)\n", val);
	return 0;
}

static const struct i2c_device_id mcu_s105_id[] = {
	{ "mcu_s105", 0 },
	{ }
};
MODULE_DEVICE_TABLE(i2c, mcu_s105_id);

static const struct of_device_id mcu_s105_of_match[] = {
	{ .compatible = "innohi,mcu_s105" },
	{ }
};
MODULE_DEVICE_TABLE(of, mcu_s105_of_match);

static struct i2c_driver mcu_s105_driver = {
	.driver = {
		.name = "mcu_s105",
		.of_match_table = mcu_s105_of_match,
	},
	.probe = mcu_s105_probe,
	.id_table = mcu_s105_id,
};
module_i2c_driver(mcu_s105_driver);
MODULE_LICENSE("GPL");
