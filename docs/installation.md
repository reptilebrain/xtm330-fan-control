# Install and monitor Fan 1 control

**Recommended for OpenWrt 25.12.5** · [HardHQ APK repository](https://apk.hardhq.com/)

**Firmware warning.** On this XTM 330, OpenWrt 25.12.6 lost all seven Ethernet ports. [Boot tests and recovery to 25.12.5](test-report.md#boot-and-recovery-on-2026-12-14).

Back up the router first. [Verify the key and add the repository once](packaging.md#install-from-hardhq).
If you installed files manually, [review migration steps](packaging.md#existing-manual-installations) before proceeding. [Check cooling safety](installation.md#safety-warning) and stay with the router during installation.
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

Verify the HardHQ public key and signature first. [Hardware checks](test-report.md#published-apks-on-2026-12-13) covered 0.5.2-r2 running alone and a reboot with all three published packages installed. Clean installation remains untested. Do not install over manual files. [Review cooling safety first](installation.md#safety-warning). [Verify the APK](packaging.md#download-and-verify) and read the [migration precautions](packaging.md#existing-manual-installations) before the [installation trial](packaging.md#clean-device-trial-unverified). The manual steps below are an alternative.

[Signed upgrade from 0.5.2-r1 to 0.5.2-r2](test-report.md#signed-apk-upgrade-on-2026-12-13), [reboot](test-report.md#signed-package-reboot-on-2026-12-13) and [removal and reinstallation](test-report.md#removal-and-reinstallation-on-2026-12-13) verified on one XTM 330 with both companions installed.

## Safety warning

**Do not leave the appliance unattended for 24/7 use until you have verified
temperatures and fan operation under real CPU and network load.** Cooling needs
depend on ambient temperature, workload, dust, fan condition, and hardware
revision. Keep a way to recover the router if the fan does not respond as
expected.

Keep console access or another recovery path available. For a manually
installed script, use the steps below. For an APK-managed installation,
read the [package notes](packaging.md) before changing any files.

## Tested environment

The observations below apply to one physical unit. Compatibility with
other XTM 330 revisions and other appliances remains unverified.

- WatchGuard XTM 330
- OpenWrt 25.12.0 and 25.12.5
- Winbond W83793 at `/sys/bus/i2c/devices/0-002d`
- fan tachometer: `fan1_input`
- fan control: `pwm1`
- usable temperature sensors: `temp5_input` and `temp6_input`

On the tested unit, `temp1_input` through `temp4_input` report `-128000` and
must not be used. The original fan speed was about 10,975 RPM. A supervised
calibration found that the fan stopped at PWM 72, 76, and 80. PWM 84 was the
lowest tested value that kept it running, at about 1,700 RPM. Idle temperature
stabilized around 40–45 °C. These are observations from one unit, not safety
limits or guaranteed results.

Confirm `flock` is available and the board model is `WatchGuard XTM 330 (NC5AE7)`.
Read the [hardware calibration data](HARDWARE.md#fan-calibration) and
[controller startup sequence](controller.md#curve-aware-startup-in-052) before starting.
Through 0.5.1-r1, initial programming requests PWM 252 and the fan can take several minutes to slow down. Starting with 0.5.2-r1, the initial PWM depends on the curve and sensor readings. Check the tachometer and alarm before starting. A fault can leave the controller at manual PWM 252.

## Install

From the repository root on the workstation, replace the example address
with your router's SSH destination. Check for an existing installation
and back up the script and saved curve before copying anything.
Use `scp` without `-O` if your client already uses the legacy SCP protocol.

```sh
scp -O xtm330_fan root@192.168.1.1:/etc/init.d/xtm330_fan
ssh root@192.168.1.1
```

On the router, make the script executable and start it under supervision.

```sh
chmod +x /etc/init.d/xtm330_fan
/etc/init.d/xtm330_fan enable
/etc/init.d/xtm330_fan start
```

To prevent it from running on future boots:

```sh
/etc/init.d/xtm330_fan disable
```

Disabling the service does not undo settings already programmed into the chip.
Use the restore steps below or reboot after disabling it.

## Monitor

Show the current temperatures, PWM, fan speed, modes, and channel mappings:

```sh
/etc/init.d/xtm330_fan status
```

Unavailable sysfs values are reported individually so the remaining values can
still be inspected.

Watch PWM, fan speed, and both valid temperature inputs:

```sh
D=/sys/bus/i2c/devices/0-002d

while true; do
    echo "PWM: $(cat $D/pwm1)  RPM: $(cat $D/fan1_input)  T5: $(cat $D/temp5_input)  T6: $(cat $D/temp6_input)"
    sleep 5
done
```

Temperatures are reported in millidegrees Celsius, so `41000` means 41 °C.
You can also inspect the active mappings and modes:

```sh
D=/sys/bus/i2c/devices/0-002d
cat $D/temp5_auto_channels_pwm $D/temp6_auto_channels_pwm
cat $D/temp5_pwm_enable $D/temp6_pwm_enable
```

## Restore manual or boot-default behaviour

Stop the service to disconnect both temperature channels from PWM1 and set a
high manual value (252):

```sh
/etc/init.d/xtm330_fan stop
```

For the device's normal boot-time behaviour, disable the service and reboot:

```sh
/etc/init.d/xtm330_fan disable
reboot
```

## Troubleshooting

If readings are missing, check the W83793 driver and the paths above.
If the fan stops, the alarm is active or temperatures keep rising,
restore high manual cooling, verify actual RPM and use your recovery
plan if the controller does not respond. An invalid saved curve can
also trigger the [manual fallback](controller.md#luci-05-integration).
Check the saved file before restarting.

[Back to the documentation index](../README.md#documentation)
