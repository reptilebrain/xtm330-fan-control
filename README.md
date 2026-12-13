# WatchGuard XTM 330 fan control for OpenWrt

[Build, install and remove the OpenWrt APK](packaging/README.md)

This repository contains one small OpenWrt init script that configures quieter,
temperature-controlled fan operation on a WatchGuard XTM 330. It programs the
on-board Winbond W83793 hardware-monitoring chip, so fan control continues in
hardware after startup and needs no background process.

This has been tested on **one physical XTM 330 only**. It is not a claim of
compatibility with every XTM 330 revision or any other appliance.

See [HARDWARE.md](HARDWARE.md) for the verified board inventory, fan
calibration data, thermal test results, evidence levels, and remaining hardware
unknowns.

See the [FAN2 test report](FAN2-2026-12-13.md) for the PWM2 and PWM3 trials.
The control channel for the spare header remains unverified.

## Tested environment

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

## How it works

The W83793 supports SmartFanII, a hardware fan curve with seven temperature/PWM
points per temperature channel. The script sets `temp5_pwm_enable` and
`temp6_pwm_enable` to `2` (SmartFanII on the tested driver), then maps both
sensors to PWM1 with `temp5_auto_channels_pwm=1` and
`temp6_auto_channels_pwm=1`. When both sensors request a speed, the chip uses
the more critical request.

W83793 PWM values are effectively quantized in steps of 4. The same tested
curve is installed for both temp5 and temp6:

| Temperature | PWM |
| ---: | ---: |
| 30 °C | 84 |
| 40 °C | 84 |
| 46 °C | 84 |
| 50 °C | 84 |
| 54 °C | 88 |
| 57 °C | 96 |
| 60 °C | 252 |

The response is strongly non-linear on the tested fan: PWM 88 produced roughly
2,000–3,300 RPM depending on its previous speed, PWM 92 about 5,000–5,450 RPM,
and PWM 96 about 9,060 RPM. Do not reduce the minimum below 84 without
calibrating the specific fan and verifying that it cannot stall.

At startup, the script waits up to 30 seconds for the W83793 sysfs interface.
It verifies every required file, temporarily disconnects temp5 and temp6 from
PWM1, sets PWM1 to 252 during programming, and installs both curves. It then
switches each disconnected sensor through Thermal Cruise mode (`3`) and back to
SmartFanII so the W83793 re-evaluates the curve before reconnecting both
sensors. Running it again reloads the saved or default curve. It does
not alter unrelated W83793 settings. If full configuration validation or a
configuration write fails, the script makes a best-effort attempt to disconnect
both sensors from PWM1 and set the fan to the safe manual value 252. That
fallback does not depend on the SmartFan curve attributes being available.

## Live updates in 0.5.1

The previous live path forced PWM 252 on every edit. In one observed
restore, PWM returned to 84 after 133 seconds and the fan settled near
1,800 RPM after roughly 145 seconds.

Live updates now disconnect only the cooler channel first (Temp 5 on a
tie). The other sensor remains mapped to PWM1. The script checks the new
table and mode while disconnected, reconnects the sensor and verifies its
mapping before changing the other channel. During each update the fan
temporarily follows a single sensor. Identical curves skip hardware writes.
The normal live path never writes pwm1 directly. The controller may still
increase speed if requested by a curve or during a mode transition.

Boot, explicit service start, stop and recovery still use the high manual
setting. Failed live updates attempt to restore the previous curve via the
full programming path. Tests on temporary files cover both sensor orders
and a failed reconnection. These tests cannot measure physical fan speed.

### Live save and restore on 2026-12-13

On one XTM 330 running OpenWrt 25.12.5, the operator used LuCI 0.5.1 to
change two points and restore the reference curve. Both curves request
the same PWM around the observed 44–45 °C, so this test isolates the effect
of reprogramming the controller.

| Temperature | 30 °C | 40 °C | 46 °C | 50 °C | 54 °C | 57 °C | 60 °C |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Test PWM | 84 | 84 | 84 | 84 | 92 | 104 | 252 |
| Restored PWM | 84 | 84 | 84 | 84 | 88 | 96 | 252 |

| Router time (CET) | Observation |
| --- | --- |
| 16:54:17 | The service logged the first live save. |
| 16:54:18 | Monitoring began. Both hardware tables and the saved file matched the test curve. |
| 16:54:37 | The service logged the restore. Both tables and the saved file returned to the reference values. The fan read 1,839 RPM immediately before, during and after this log entry. |
| 16:55:11 | Monitoring ended at PWM 84 and 1,839 RPM. |

Across the roughly one-second samples, PWM stayed at 84, Fan 1 measured
1,821–1,841 RPM and the alarm stayed clear. The restore showed no sustained
full-speed excursion. Sampling began one second after the first save and
cannot exclude short transients between readings. This trial did not cover
higher loads, recovery from a hardware fault or persistence across a reboot.

## LuCI 0.5 integration

The script requires flock. On the tested OpenWrt 25.12.5 unit it is
available at /usr/bin/flock. Start, stop and apply operations use the same
nonblocking lock. Keep the script enabled for persistence across reboots.

The optional /etc/xtm330-fan.curve file stores seven comma-separated
temperature:PWM pairs, for example `30:84,40:84,46:84,50:84,54:88,57:96,60:252`.
Without this file the built-in reference curve is used. Invalid saved data
triggers an attempt to select manual PWM 252. Keep a backup before upgrading
firmware. Manual file copies may need to be restored after sysupgrade.

The editor calls `check_curve NEXT EXPECTED` before confirmation. This is
read-only. Both strings must contain seven points with strictly rising
integer temperatures between 30 and 60 °C and nondecreasing PWM multiples
of four between 84 and 252. Point 5 requires PWM ≥88 by 54 °C and point 6
requires PWM ≥96 by 57 °C. Point 7 must be 60:252.

The `apply_curve NEXT EXPECTED` command repeats validation under lock.
Both channels must match EXPECTED in SmartFanII mode on PWM1. The model
and chip must match, both sensors must be in [0,60) °C, the tachometer
must report positive RPM and the alarm must be clear. After programming
the new tables the script checks both channels and current readings before
atomically replacing the saved file. On failure it tries the previous
tables and then manual PWM 252 if recovery fails. This cannot guarantee
recovery from loss of power or hardware failure.

Use `sh tests/curve.sh` from the repository root to exercise the script
with temporary files. Tests cover validation, stale state, alarms, restart,
failed persistence and fallback. See the live save and restore results above
for physical measurements.

## Install

Copy the script to the router and enable it:

```sh
scp xtm330_fan root@192.168.1.1:/etc/init.d/xtm330_fan
ssh root@192.168.1.1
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

## Safety warning

**Do not leave the appliance unattended for 24/7 use until you have verified
temperatures and fan operation under real CPU and network load.** Cooling needs
depend on ambient temperature, workload, dust, fan condition, and hardware
revision. Keep a way to recover the router if the fan does not respond as
expected.

Reports from other XTM 330 owners are welcome. Please include the hardware
revision, OpenWrt version, relevant sysfs paths, idle/load temperatures, PWM
values, and observed RPM.

## License

MIT. See [LICENSE](LICENSE).
