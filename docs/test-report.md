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

## Startup and upgrade on 2026-12-13

One WatchGuard XTM 330 (NC5AE7) ran OpenWrt 25.12.5 with LuCI 0.8.0-r2,
LCD 0.8.0-r1 and the saved reference curve. The previous fan APK
(0.1.0-r1) requested 252 on startup. At 25.6 seconds of uptime the
controller reported PWM 248 and 11,157 RPM. The first observed PWM 84
was at 156.2 seconds, followed by 1,819 RPM at 176.3 seconds.

After an off-device backup and transaction simulation, the operator
upgraded directly from 0.1.0-r1 to a locally built 0.5.2-r1 candidate.
At 44 °C the post-upgrade hook selected 84. All 17 samples taken about
one second apart around the upgrade showed PWM 84, 1,824–1,829 RPM and
no alarm. The monitoring interval cannot exclude shorter transients.

After one reboot the service logged a startup target of 84. The first
history sample showed 11,157 RPM and the next, five seconds later, showed
3,075 RPM. The first SSH reading at 23.95 seconds of uptime showed
43 °C on both sensors, PWM 84, 3,075 RPM and no alarm. At 90 seconds
the fan still ran at about 2,890 RPM. The [calibration](HARDWARE.md#fan-calibration)
also recorded different speeds at the same PWM depending on prior speed.
This run demonstrates earlier PWM reduction, not a one-second spin-down
or a guaranteed final RPM. Ramp timing remained 3,200 ms down and 100 ms up.

Both active tables, channel mappings, boot links and 17 configuration
file hashes survived the upgrade and reboot. LuCI detected both services
and seven ports, history resumed and the LCD API reported online.
Hot starts, invalid readings and fan faults were simulated only. This
trial did not test a clean installation, removal or a power cycle.

## Signed APK upgrade on 2026-12-13

One WatchGuard XTM 330 (NC5AE7) running OpenWrt 25.12.5 and APK 3.0.5
upgraded `xtm330-fan-control` from **0.5.2-r1** to **0.5.2-r2** in a
[combined three-package transaction](https://github.com/reptilebrain/luci-app-xtm330/blob/main/docs/distribution.md#signed-upgrade).
The router rejected all three signatures before the verified HardHQ
public key was added to `/etc/apk/keys/`. Its default trust store then
accepted all three. The operator simulated the offline upgrade first.
No trust bypass or force options were used.

The upgrade hook selected PWM 84 and configured SmartFanII. In 17
samples roughly one second apart, both sensors read 44 °C, fan speed
ranged from 2,928 to 2,954 RPM, PWM stayed at 84 and the alarm stayed
clear. Both sensors remained mapped to PWM1 in every sample. The two
active seven-point tables and saved curve matched the backup. Sampling
cannot exclude shorter transients. No load or stall tests were performed.

The upgrade itself did not include a reboot or removal. Clean installation
remains unverified on hardware.

## Signed package reboot on 2026-12-13

A separate normal reboot on the same XTM 330 (NC5AE7, OpenWrt 25.12.5)
confirmed automatic startup with LuCI 0.8.0-r3, LCD 0.8.0-r2 and fan
control 0.5.2-r2 installed together. The boot ID changed and SSH
returned after 42 seconds. No manual service restart was needed.

The package inventory and startup links were unchanged. All 17
configuration files, 26 package files and both APK public keys matched
their pre-reboot SHA-256 hashes.

The startup log confirmed SmartFanII configuration with a PWM1 target
of 84. At 25.37 seconds of uptime the first reading was PWM 84 and
2,928 RPM. In 12 subsequent samples both sensors read 43 °C, PWM stayed
at 84, fan speed ranged from 2,903 to 2,928 RPM and the alarm stayed
clear. Both active curves and PWM1 mappings matched the pre-reboot
values. At 76.73 seconds the fan ran at 2,941 RPM. These observations
cannot establish the exact transition time or exclude earlier transients.

## Removal and reinstallation on 2026-12-13

On one WatchGuard XTM 330 (NC5AE7) running OpenWrt 25.12.5, the operator
backed up the system, simulated each transaction and removed only
`xtm330-fan-control` 0.5.2-r2. The other two packages in the signed set
(LuCI 0.8.0-r3, LCD 0.8.0-r2, fan control 0.5.2-r2) stayed installed.
The same signed APK passed default trust verification and was reinstalled
offline without force options or a trust bypass. APK warned about missing
cached indexes. The boot ID did not change.

The installed service and all four APK hooks matched the release tag.
The package files and startup link disappeared. The saved curve remained
intact. The stop hook disconnected both sensor mappings and set manual
PWM1 to 252. Both sensors read 43 °C and fan speed peaked at 11,250 RPM.
LuCI reported fan control unavailable while LCD and settings remained
available. The LCD daemon kept its PID and panel RPC showed page 3 then 0.

After reinstallation LuCI detected the controller again. SmartFanII
restored both active curves, both PWM1 mappings and PWM 84. Speed
remained high briefly before returning to 2,934 RPM at follow-up.
**The 13 December removal trial did not cover rebooting without this package.** Arrange
replacement cooling control before any such reboot.

While the package was absent, the LuCI history process kept its PID
and the latest sample advanced by 10 seconds between reads. The dashboard
and fan JavaScript files served over HTTP matched disk.

All seven port link states and speeds matched. No fan alarm appeared in
32 samples about one second apart. Shorter transients cannot be excluded.
After reinstallation the package inventory, APK world file, startup link
targets and hashes of 17 configuration files, 26 package files and both
APK public keys matched the backup. This test did not cover standalone
operation, an authenticated browser session or physical panel checks.

## Published APKs on 2026-12-13

One WatchGuard XTM 330 (NC5AE7) on OpenWrt 25.12.5 ran LuCI 0.8.0-r4,
LCD 0.8.0-r3 and fan control 0.5.2-r2 individually on an existing system.
The operator simulated each transaction and installed the downloaded
GitHub Release APKs offline using the default trust store. No force
options or signature bypass were used. Only offline index warnings
appeared. Each single-package state retained 172 packages and all 17
configuration files. Only the two companions were absent.

With only fan control installed, SmartFanII retained both active curves,
sensor mappings and automatic modes. The service check showed PWM 84
and 2,922 RPM. The controller had been configured before the other two
packages were removed.

During the LCD-only and LuCI-only tests the stop hook selected manual
PWM 252. Across 46 samples about one second apart during the full sequence,
temperatures ranged from 42 to 44 °C, speed peaked at 11,250 RPM and no
alarm was observed. Reinstallation restored both mappings and curves,
PWM 84 and a follow-up reading of 2,941 RPM. Do not rely on manual
cooling surviving a reboot without the controller.

### Reboot with all three published packages

The installed APK identifiers and registered hook IDs matched the
release downloads. The boot ID changed and SSH returned after 42 seconds.
No manual service restart was needed. All 174 packages, APK world entries,
startup link targets and hashes of 26 package files, 17 configuration
files and both public keys matched the pre-reboot backup.

SmartFanII logged a startup target of 84. The first reading at 25.35 s
uptime showed PWM 84 and 2,903 RPM. In 15 samples from 25.66 to 39.90 s
both sensors read 42 °C, PWM stayed at 84, speed ranged from 2,896 to
2,915 RPM and the alarm stayed clear. The active curves, modes and
mappings matched. Earlier transients were outside the observation window.

These checks did not cover a clean image, boot with only one component,
an authenticated browser session or physical panel interaction.

## Boot and recovery on 2026-12-14

On one WatchGuard XTM 330 (NC5AE7) with OpenWrt 25.12.5 and xtm330-fan-control 0.5.2-r2,
SmartFanII started with only the fan package installed. Both sensor mappings were active at PWM1 84. With fan autostart disabled, both mappings were off and a temporary script maintained manual PWM1 252.

The individual fan upgrade awaits the next signed release.

Five supervised boots covered each package alone, history and LCD
disabled together, and fan autostart disabled separately. The 17 settings
files and two public keys matched after each boot. **A temporary cooling
script selected manual PWM1 252 when fan control was absent or disabled.**
Do not rely on an earlier hardware setting surviving a reboot.

The official 25.12.6 image lost all seven Ethernet ports during PHY setup.
After serial failsafe recovery to 25.12.5 and signed offline reinstall,
the 17 settings files, both keys and all 26 XTM package files matched
the original hashes. Both automatic tables matched the saved curve and fan 1 settled near 1,790 RPM without an alarm.

[Serial recovery and firmware limits](https://github.com/reptilebrain/luci-app-xtm330/blob/dd27fc3e4ca4794a76e75d7a8047af118bdfd15e/docs/serial-recovery.md) covers the separate archive permissions issue,
the 46 other package version changes and the driver fix awaiting testing.
Clean installation, interactive browser and keypad checks after recovery,
and recovery from a failed APK hook on hardware remain unverified.

## OpenWrt package updates on 2026-12-14

One WatchGuard XTM 330 (NC5AE7) stayed on OpenWrt 25.12.5
(`r33051-f5dae5ece4`). Comparing the recovered system before the first
update with the final reboot showed 54 version changes across the same
174 installed packages. The earlier count of 46 compares the inventories
immediately before and after firmware recovery. All three XTM packages
kept their versions throughout the updates.

After a verified backup and a simulation, the final transaction upgraded
only `netifd` (2026.02.26~cbb83a18-r1 to r2) and `odhcp6c`
(2026.06.20~07d324ee-r1 to 2026.06.27~10a52220-r3). After a serial-monitored
reboot, the binaries and both DHCP scripts matched the staged files.
SHA-256 checks matched the pre-transaction baseline for 20 settings,
key and APK state files and 23 files from the XTM package lists.
The earlier recovery check covered 26 XTM files.

With `xtm330-fan-control` 0.5.2-r2, the startup log confirmed SmartFan II
for temp5 and temp6 on PWM1. The saved curve was unchanged. Before the
final update, both sensors read 43 °C at 2,928 RPM. After reboot, both
read 42 °C at 2,909 RPM and later 2,818 RPM. PWM1 stayed at 84 in those
samples and the alarm was clear. This was an automatic startup check.
No manual PWM sweep or FAN2 test was performed.

All seven Ethernet ports retained their link states. IPv4 WAN and LAN
addresses were unchanged and DNS resolution worked. WAN6 remained
pending without a global IPv6 address, as before the update. After
refreshing the configured feeds, `apk list --upgradable` returned no
entries at the time of the check. OpenWrt 25.12.6 was not retested.

[Back to the documentation index](../README.md#documentation)
