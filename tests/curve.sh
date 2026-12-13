#!/bin/sh
# Run only against temporary stand-ins for sysfs.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
sed -e "s|/tmp/sysinfo/model|$d/model|g" -e "s|/var/run/xtm330_fan.lock|$d/lock|g" xtm330_fan > "$d/script"
. "$d/script"
DEVICE=$d
CURVE_FILE=$d/saved
echo 'WatchGuard XTM 330 (NC5AE7)' > "$d/model"
echo w83793 > "$d/name"
echo 1800 > "$d/fan1_input"
echo 0 > "$d/fan1_alarm"
echo 84 > "$d/pwm1"
for sensor in 5 6; do
	echo 46000 > "$d/temp${sensor}_input"
	touch "$d/temp${sensor}_pwm_enable" "$d/temp${sensor}_auto_channels_pwm"
	for i in 1 2 3 4 5 6 7; do
		touch "$d/temp${sensor}_auto_point${i}_temp" "$d/temp${sensor}_auto_point${i}_pwm"
	done
done
echo "Other model" > "$d/model"
if start || stop; then exit 1; fi
[ "$(cat "$d/pwm1")" = 84 ]
echo "WatchGuard XTM 330 (NC5AE7)" > "$d/model"
start
stop
[ "$(cat "$d/pwm1")" = 252 ]
start
matches_curve "$DEFAULT_CURVE"
new=31:84,40:84,46:84,50:88,54:92,57:100,60:252
for bad in 30:84 "30:80,${new#*,}" "30:85,${new#*,}" "40:84,${new#*,}" "$new," "${new%:*}:248" "30:96,${new#*,}" "$new;id"; do
	if apply_curve "$bad" "$DEFAULT_CURVE"; then exit 1; fi
done
[ ! -e "$CURVE_FILE" ]
echo 1 > "$d/fan1_alarm"
if apply_curve "$new" "$DEFAULT_CURVE"; then exit 1; fi
echo 0 > "$d/fan1_alarm"
# Observe every simulated write, including transient states between calls.
echo 84 > "$d/pwm1"
write_value() {
	printf '%s %s\n' "${2##*/}" "$1" >> "$d/writes"
	printf '%s\n' "$1" > "$2"
	if [ "$(cat "$d/temp5_auto_channels_pwm")$(cat "$d/temp6_auto_channels_pwm")" = 00 ]; then
		touch "$d/both_off"
	fi
}
for hot in 5 6; do
	echo 44000 > "$d/temp5_input"
	echo 44000 > "$d/temp6_input"
	echo 46000 > "$d/temp${hot}_input"
	: > "$d/writes"
	apply_curve "$new" "$DEFAULT_CURVE"
	matches_curve "$new"
	[ "$(head -1 "$d/writes")" = "temp$((11-hot))_auto_channels_pwm 0" ]
	apply_curve "$DEFAULT_CURVE" "$new"
	matches_curve "$DEFAULT_CURVE"
	[ ! -e "$d/both_off" ]
	[ "$(cat "$d/pwm1")" = 84 ]
	if grep -q '^pwm1 ' "$d/writes"; then exit 1; fi
done
: > "$d/writes"
apply_curve "$DEFAULT_CURVE" "$DEFAULT_CURVE"
[ ! -s "$d/writes" ]
apply_curve "$new" "$DEFAULT_CURVE"
matches_curve "$new"
[ "$(cat "$CURVE_FILE")" = "$new" ]
if apply_curve "$DEFAULT_CURVE" "$DEFAULT_CURVE"; then exit 1; fi
start
matches_curve "$new"
# A failed first reconnection must prevent the second live update.
write_value() {
	if [ "$2" = "$d/temp5_auto_channels_pwm" ] && [ "$1" = 1 ] && [ ! -e "$d/fault" ]; then
		touch "$d/fault"
		return 0
	fi
	printf '%s\n' "$1" > "$2"
}
if apply_curve "$DEFAULT_CURVE" "$new"; then exit 1; fi
[ -f "$d/fault" ]
matches_curve "$new"
[ "$(cat "$d/pwm1")" = 252 ]
[ "$(cat "$CURVE_FILE")" = "$new" ]
# Inject a persistence failure after programming.
mv() { return 1; }
if apply_curve "$DEFAULT_CURVE" "$new"; then exit 1; fi
matches_curve "$new"
[ "$(cat "$CURVE_FILE")" = "$new" ]
echo broken > "$CURVE_FILE"
if start; then exit 1; fi
[ "$(cat "$d/pwm1")" = 252 ]
[ "$(cat "$d/temp5_auto_channels_pwm")" = 0 ]
[ "$(cat "$d/temp6_auto_channels_pwm")" = 0 ]
echo 'Simulated fan tests passed'
