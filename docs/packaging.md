# OpenWrt packaging for xtm330-fan-control

Target the WatchGuard XTM 330 (NC5AE7) on OpenWrt 25.12.5.
This is a standalone APK build for a running router. A firmware image
build and an attended firmware upgrade are separate workflows.

[Component compatibility and lifecycle tests](https://github.com/reptilebrain/luci-app-xtm330/blob/main/docs/distribution.md) · [Signing review and proposed HardHQ feed](https://github.com/reptilebrain/luci-app-xtm330/blob/main/docs/distribution.md#signing-review)

## Verification status

The download examples below refer to the published 0.5.1-r1 build.
The source builds 0.5.2-r1. A local candidate was tested in a direct
upgrade from 0.1.0-r1 and a reboot on one device. See the
[separate measurements](test-report.md#startup-and-upgrade-on-2026-12-13).
An upgrade from 0.5.1-r1 has not been tested on hardware.

### Original migration

On 13 December 2026, one NC5AE7 running OpenWrt 25.12.5 (APK 3.0.5)
was migrated from manual copies of all three projects. The operator backed
up the configuration, program files, boot links and saved settings, verified
the archives off-device and simulated the combined transaction first.
The migration used locally verified, unsigned APKs with dependencies
already present. The three packages owned all 20 former manual program
files. All 26 installed package files matched their hashes.

Both active tables, PWM1 mappings and the saved curve matched the backup.
Fan 1 briefly reached 11,250 RPM. PWM returned to 84 and the fan settled
around 1,812 RPM with no alarm. The migration used [0.1.0-r1](https://github.com/reptilebrain/xtm330-fan-control/releases/tag/v0.1.0-r1). It already included the [0.5.1 live-update behavior](controller.md#live-updates-in-051). Package 0.5.1-r1 aligns the version with that behavior. The controller files and hooks are unchanged. The package upgrade was tested only in an isolated SDK database.

All three services were enabled. The router was not rebooted during migration. Removal
was simulated on the router. A clean installation, in-place APK upgrade,
actual removal, reinstall, signed feed and firmware upgrade have not been
verified during that trial. The installation and removal examples below are for supervised testing only. As an alternative, use the [manual installation guide](installation.md) for a fresh setup.

Read the [cooling safety checks](installation.md#safety-warning) before any installation or removal.

## Download and verify

**[Latest release](https://github.com/reptilebrain/xtm330-fan-control/releases/latest)** · [OpenWrt APK (0.5.1-r1)](https://github.com/reptilebrain/xtm330-fan-control/releases/download/v0.5.1-r1/xtm330-fan-control-0.5.1-r1.apk) · [SHA-256](https://github.com/reptilebrain/xtm330-fan-control/releases/download/v0.5.1-r1/xtm330-fan-control-0.5.1-r1.apk.sha256) · [Release notes](https://github.com/reptilebrain/xtm330-fan-control/releases/tag/v0.5.1-r1)

Save both files from this release in the same directory. On a Linux workstation, run the following command and check for `OK` before transferring either file.

```sh
sha256sum -c xtm330-fan-control-0.5.1-r1.apk.sha256
```

Stop if verification fails. The release is unsigned. A matching checksum detects corruption but cannot authenticate the publisher. Review the source independently. Other builds of the same version can differ, so always use the matching checksum.

The [hardware test](#verification-status) covered migration on one device with LuCI 0.8.0-r2, LCD 0.8.0-r1 and fan 0.1.0-r1. For an existing manual installation, [review the migration precautions](#existing-manual-installations) before making changes. For a supervised package trial, follow the [clean-device procedure](#clean-device-trial-unverified). The manual guide above remains an alternative for a fresh setup. Keep the APK and checksum off the router for recovery.

## Build and verify

Use a clean checkout on x86-64 Linux with Git, curl, GNU coreutils,
findutils, Python 3, tar and zstd. Run from the repository root on a revision containing `packaging/build.sh`.

```sh
./packaging/build.sh
cd dist
sha256sum -c xtm330-fan-control-0.5.2-r1.apk.sha256
```

The script verifies the pinned OpenWrt SDK archive before extraction,
then uses its apk-tools and fakeroot. It checks ownership, exercises
installation and removal with dependency stubs and scripts disabled in
an isolated APK database, and tests the embedded hooks with mock services.
The GitHub Actions test job uploads the APK and checksum. The checksum
detects corruption. Verify the source and build independently before
trusting an unsigned package. Never install artifacts from unreviewed PRs.

For an experimental signed build, set `APK_SIGN_KEY` to an absolute path to a private APK
signing key outside the checkout. Install the matching trusted public key
on the router separately. CI builds are unsigned.

## Clean-device trial (unverified)

Required packages include `busybox kmod-hwmon-w83793`.
Check that BusyBox provides flock and that the W83793 driver is loaded.
Monitor cooling on hardware. Starting the controller can raise fan speed
temporarily. Installation applies the saved curve or the built-in defaults.

Never install an APK over a manual installation. Review the [migration precautions](#existing-manual-installations) first.

If the package manager reports a non-repository package, keep a copy
off-device and use `--force-non-repository` only for the verified local APK.

Transfer the APK and matching checksum to `/tmp` over SSH. Before installing, simulate the transaction by adding `--simulate` after `apk add` in the command below. Stop on errors or unexpected changes. Check
the device model and confirm a recovery plan, then run these commands on the router for an independently verified unsigned release or local build. Omit `--allow-untrusted` for trusted
signed builds.

```sh
cd /tmp
test "$(cat /tmp/sysinfo/model)" = 'WatchGuard XTM 330 (NC5AE7)' &&
    sha256sum -c xtm330-fan-control-0.5.1-r1.apk.sha256 &&
    apk add --allow-untrusted ./xtm330-fan-control-0.5.1-r1.apk
/etc/init.d/xtm330_fan status
```

The install hook enables and starts the service. To test a higher
package revision, use the same `apk add` command with the new filename.
The upgrade hook is designed to preserve the boot enable flag and restart enabled services.
For the fan controller this reapplies the curve, with no resident daemon.

## Existing manual installations

Back up existing files and service settings off the device first.
Check for unmanaged files at the package destinations. Do not force
overwrites. During the hardware trial the W83793 continued controlling the fan while
the old script was moved aside. Stopping and disabling the manual
service first is a different procedure. Stop requests high manual PWM
252. Plan a supervised maintenance window and ensure cooling throughout. Keep /etc/xtm330-fan.curve in place. Move the old init script.
Check /etc/sysupgrade.conf for stale entries for the old script.
Monitor RPM and temperatures throughout the transition.

If installation fails, restore the backed-up files and previous service
state before rebooting.

## Removal trial (unverified on hardware)

Check the planned transaction with `apk del --simulate xtm330-fan-control` first.
Back up user data and stop if the transaction includes unrelated packages.
The stop command requests manual PWM1 at 252 before removal. Verify
RPM and temperature and arrange replacement cooling control before
rebooting. The hardware state is not guaranteed across a reboot.

```sh
apk del xtm330-fan-control
```

The saved curve is outside the package file list and should remain available for reinstall.

For **complete removal**, only after successful removal and a backup,
explicitly delete the saved curve with `rm -f /etc/xtm330-fan.curve`.
The package adds a sysupgrade keep rule for that file while installed.

## Firmware upgrades

Save the APK and user data off-device before a firmware upgrade.
Custom APKs are not available from the official OpenWrt feeds.

[Back to the documentation index](../README.md#documentation)
