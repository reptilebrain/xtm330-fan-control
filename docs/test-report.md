# Fan curve verification

## Local simulation

Use `sh tests/curve.sh` from the repository root to exercise the script
with temporary files. Tests cover validation, stale state, alarms, restart,
failed persistence and fallback. See the live save and restore results below
for physical measurements.

## Live save and restore on 2026-12-13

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

See [hardware and thermal measurements](HARDWARE.md), the [FAN2 trials](FAN2-2026-12-13.md)
and [package migration results](packaging.md#verification-status) for separate tests.

## Reporting results

Reports from other XTM 330 owners are welcome. Please include the hardware
revision, OpenWrt version, relevant sysfs paths, idle/load temperatures, PWM
values, and observed RPM.

[Back to the documentation index](../README.md#documentation)
