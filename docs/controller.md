# Fan curves and LuCI integration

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

## Curve-aware startup in 0.5.2

The script waits up to 30 seconds for the W83793 sysfs interface. On each
start it validates the saved curve (or the default if absent) and checks
for a spinning fan, a clear alarm and two readable nonnegative temperatures.
It takes the hotter reading in millidegrees and uses the first curve point
at or above it. With the default curve, 45 °C selects 84, 50.001 °C selects
88 and anything above 57 °C selects 252. This conservative rounding only
sets the starting PWM. The W83793 controls subsequent changes.

After checking the required files the script disconnects both sensors from
PWM1, writes the starting PWM and installs both tables. It switches each
sensor through Thermal Cruise (3) and back to SmartFanII (2) to force
re-evaluation, reconnects both sensors and checks the tables and mappings.
The chip's ramp timing is unchanged. The fan can still run at full speed
before the init script starts. Earlier packages always requested 252
during programming, even when both sensors were cool.

For invalid sensor readings, an active alarm, zero RPM, an invalid saved
curve or configuration failure, startup attempts to disconnect both channels
and set manual PWM 252. This fallback does not require the curve attributes.
Investigate the cause before retrying. Stop and rollback still request 252.
See the [startup measurements](test-report.md#startup-and-upgrade-on-2026-12-13).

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

## LuCI 0.5 integration

The script requires `flock`. On the tested OpenWrt 25.12.5 unit it is
available at `/usr/bin/flock`. Start, stop and apply operations use the same
nonblocking lock. Keep the script enabled for persistence across reboots.

The optional `/etc/xtm330-fan.curve` file stores seven comma-separated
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
and chip must match, both sensors must be at least 0 °C and below 60 °C, the tachometer
must report positive RPM and the alarm must be clear. After programming
the new tables the script checks both channels and current readings before
atomically replacing the saved file. On failure it tries the previous
tables and then manual PWM 252 if recovery fails. This cannot guarantee
recovery from loss of power or hardware failure.

For measured results and failure simulations see the [test report](test-report.md).
Review [cooling and recovery precautions](installation.md#safety-warning) before applying changes.

[Back to the documentation index](../README.md#documentation)
