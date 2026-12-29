// SPDX-License-Identifier: GPL-2.0
#include <linux/gpio.h>
#include <linux/of.h>
#include <linux/of_gpio.h>
#include <linux/platform_device.h>
#include <linux/delay.h>
#include <linux/module.h>

static int gpio_innohi_probe(struct platform_device *pdev)
{
	struct device *dev = &pdev->dev;
	struct device_node *child;

	for_each_available_child_of_node(dev->of_node, child) {
		const char *label = NULL, *mode = NULL;
		const char *prop;
		bool reset = of_property_read_bool(child, "reset-gpios");
		int gpio, val = 0;
		u32 v;

		prop = reset ? "reset-gpios" : "gpios";
		of_property_read_string(child, "label", &label);
		gpio = of_get_named_gpio(child, prop, 0);
		if (!gpio_is_valid(gpio)) {
			dev_warn(dev, "no gpio for %s: %d\n", child->name, gpio);
			of_node_put(child);
			continue;
		}
		if (gpio_request(gpio, label ? label : child->name)) {
			dev_warn(dev, "gpio_request failed %s\n", child->name);
			of_node_put(child);
			continue;
		}
		if (!of_property_read_u32(child, "default-value", &v))
			val = !!v;
		if (!of_property_read_u32(child, "boot-value", &v))
			val = !!v;
		if (reset || (!of_property_read_string(child, "default-mode", &mode) &&
		    !strcmp(mode, "out")))
			gpio_direction_output(gpio, val);
		else
			gpio_direction_input(gpio);
		if (reset && !of_property_read_u32(child, "reset-delay", &v))
			msleep(v);
		dev_info(dev, "%s gpio=%d val=%d\n", label ? label : child->name,
			 gpio, val);
	}
	return 0;
}

static const struct of_device_id gpio_innohi_of_match[] = {
	{ .compatible = "gpio-innohi" },
	{ }
};
MODULE_DEVICE_TABLE(of, gpio_innohi_of_match);

static struct platform_driver gpio_innohi_driver = {
	.probe = gpio_innohi_probe,
	.driver = {
		.name = "gpio-innohi",
		.of_match_table = gpio_innohi_of_match,
	},
};
builtin_platform_driver(gpio_innohi_driver);
MODULE_LICENSE("GPL");
