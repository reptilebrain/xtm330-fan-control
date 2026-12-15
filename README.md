# xtm330-fan-control

[![CI](https://github.com/reptilebrain/xtm330-fan-control/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/reptilebrain/xtm330-fan-control/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/reptilebrain/xtm330-fan-control)](https://github.com/reptilebrain/xtm330-fan-control/releases/latest)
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

**Recommended for OpenWrt 25.12.5** · [HardHQ APK repository](https://apk.hardhq.com/)

**Firmware warning.** On this XTM 330, OpenWrt 25.12.6 lost all seven Ethernet ports. [Boot tests and recovery to 25.12.5](docs/test-report.md#boot-and-recovery-on-2026-12-14).

Back up the router first. [Verify the key and add the repository once](docs/packaging.md#install-from-hardhq).
If you installed files manually, [review migration steps](docs/packaging.md#existing-manual-installations) before proceeding. [Check cooling safety](docs/installation.md#safety-warning) and stay with the router during installation.
After setup, review the simulation.

```sh
apk add --simulate xtm330-fan-control
```

If the proposed changes are expected, install the package.

```sh
apk add xtm330-fan-control
```

**Alternative download from GitHub Releases**

**[Latest release](https://github.com/reptilebrain/xtm330-fan-control/releases/latest)** · [Signed APK (0.5.2-r2)](https://github.com/reptilebrain/xtm330-fan-control/releases/download/v0.5.2-r2/xtm330-fan-control-0.5.2-r2.apk) · [SHA-256](https://github.com/reptilebrain/xtm330-fan-control/releases/download/v0.5.2-r2/xtm330-fan-control-0.5.2-r2.apk.sha256) · [Public key](https://github.com/reptilebrain/xtm330-fan-control/releases/download/v0.5.2-r2/hardhq-xtm330-2026.pem) · [Release notes](https://github.com/reptilebrain/xtm330-fan-control/releases/tag/v0.5.2-r2)

Verify the HardHQ public key and signature first. [Hardware checks](docs/test-report.md#published-apks-on-2026-12-13) covered 0.5.2-r2 running alone and a reboot with all three published packages installed. Clean installation remains untested. Do not install over manual files. [Review cooling safety first](docs/installation.md#safety-warning). [Verify the download and review migration steps](docs/packaging.md#download-and-verify).

### Manual alternative

1. Read the [safety checks](docs/installation.md#safety-warning) and confirm the sensor paths and recovery plan.
2. Follow the [manual installation steps](docs/installation.md#install) to copy `xtm330_fan` to `/etc/init.d/`, enable it and start it under supervision.
3. Run `/etc/init.d/xtm330_fan status` on the router and [monitor cooling](docs/installation.md#monitor) as the fan settles.

## Documentation

| Guide | What it covers |
| --- | --- |
| [OpenWrt packages](docs/packaging.md) | Verify, install, migrate or remove an APK |
| [Compatibility and distribution](https://github.com/reptilebrain/luci-app-xtm330/blob/main/docs/distribution.md) | Tested versions, lifecycle checks and signed HardHQ repository |
| [Installation and recovery](docs/installation.md) | Check hardware, install, monitor and restore manual control |
| [Controller guide](docs/controller.md) | Understand the curve, validation, live updates and LuCI integration |
| [Hardware and calibration](docs/HARDWARE.md) | Board inventory, evidence, stall points, load tests and sources |
| [Fan curve test report](docs/test-report.md) | Save and restore measurements and sampling limits |
| [FAN2 investigation](docs/FAN2-2026-12-13.md) | PWM2 and PWM3 listening trials and unresolved wiring |
| [Contributing](CONTRIBUTING.md) | Run local checks and publish releases |

## Related projects

- [luci-app-xtm330](https://github.com/reptilebrain/luci-app-xtm330) displays live readings and provides optional controls in LuCI.
- [xtm330-lcd](https://github.com/reptilebrain/xtm330-lcd) drives the physical display, keypad and Arm/Disarm indicator.

## License

[MIT](LICENSE)
