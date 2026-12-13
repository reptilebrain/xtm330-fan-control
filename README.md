# xtm330-fan-control

[![Controller W83793](https://img.shields.io/badge/controller-W83793-c8102e)](docs/HARDWARE.md)
![Tested on OpenWrt 25.12.5](https://img.shields.io/badge/OpenWrt-25.12.5-0072bc?logo=openwrt&logoColor=white)
[![MIT License](https://img.shields.io/badge/license-MIT-238636)](LICENSE)

Configure automatic cooling for **Fan 1 on the WatchGuard XTM 330**.
An OpenWrt init script programs the Winbond W83793 at startup. The chip then
regulates fan speed without a background process or LuCI.

![Seven-point fan curve in LuCI with the 54 °C point selected](docs/images/curve.png)

*The optional LuCI editor shows the reference curve with sample readings.*

## Key features

- Use the higher cooling request from two temperature sensors.
- Load a saved seven-point SmartFanII curve or the built-in reference curve.
- Check temperatures, measured RPM, PWM and sensor mappings from the command line.

## Supported hardware and requirements

Tested on **one XTM 330 (NC5AE7)** with OpenWrt 25.12.0 and 25.12.5.
Requires the W83793 driver, `flock`, working Temp 5 and Temp 6 sensors and a Fan 1 tachometer.
The spare FAN2 header remains unverified.

> **Cooling warning**
>
> The test fan stalled at PWM 72, 76 and 80. PWM 84 was the lowest running value on that unit.
> Verify RPM and temperatures under real CPU and network load before leaving the appliance unattended.

## Quick installation

1. Read the [safety checks](docs/installation.md#safety-warning) and confirm the sensor paths and recovery plan.
2. Follow the [manual installation steps](docs/installation.md#install) to copy `xtm330_fan` to `/etc/init.d/`, enable it and start it under supervision.
3. Run `/etc/init.d/xtm330_fan status` on the router and [monitor cooling](docs/installation.md#monitor) as the fan settles.

[OpenWrt APK build and migration notes](docs/packaging.md) cover the separate packaging work and its test limits.

## Documentation

| Guide | What it covers |
| --- | --- |
| [Installation and recovery](docs/installation.md) | Check hardware, install, monitor and restore manual control |
| [Controller guide](docs/controller.md) | Understand the curve, validation, live updates and LuCI integration |
| [Hardware and calibration](docs/HARDWARE.md) | Board inventory, evidence, stall points, load tests and sources |
| [Fan curve test report](docs/test-report.md) | Save and restore measurements and sampling limits |
| [FAN2 investigation](docs/FAN2-2026-12-13.md) | PWM2 and PWM3 listening trials and unresolved wiring |

## Related projects

- [luci-app-xtm330](https://github.com/reptilebrain/luci-app-xtm330) displays live readings and provides optional controls in LuCI.
- [xtm330-lcd](https://github.com/reptilebrain/xtm330-lcd) drives the physical display, keypad and Arm/Disarm indicator.

## License

[MIT](LICENSE)
