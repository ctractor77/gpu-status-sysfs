#!/usr/bin/env bash
set -o errexit
set -o nounset
set -o pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

CARD="$TMP/drm/card0/device"
mkdir -p "$CARD/hwmon/hwmon0"
printf '268435456\n' > "$CARD/mem_info_vram_used"
printf '1073741824\n' > "$CARD/mem_info_vram_total"
printf '72000\n' > "$CARD/hwmon/hwmon0/temp1_input"

cat > "$TMP/config.yml" <<'YAML'
memory_warn_percent: 20
memory_crit_percent: 90
temp_warn_c: 70
temp_crit_c: 85
poll_interval_seconds: 5
format: table
YAML

table="$("$ROOT/bin/gpu-status" --sysfs-root "$TMP/drm" --config "$TMP/config.yml" --once)"
printf '%s\n' "$table" | grep -q 'card0'
printf '%s\n' "$table" | grep -q '25'
printf '%s\n' "$table" | grep -q '72'
printf '%s\n' "$table" | grep -q 'warning'

json="$("$ROOT/bin/gpu-status" --sysfs-root "$TMP/drm" --config "$TMP/config.yml" --once --format json)"
printf '%s\n' "$json" | grep -q '"memory_percent":25'
printf '%s\n' "$json" | grep -q '"temperature_c":72'
printf '%s\n' "$json" | grep -q '"state":"warning"'

printf '1000000000\n' > "$CARD/mem_info_vram_used"
printf '90000\n' > "$CARD/hwmon/hwmon0/temp1_input"
critical="$("$ROOT/bin/gpu-status" --sysfs-root "$TMP/drm" --config "$TMP/config.yml" --once --format json)"
printf '%s\n' "$critical" | grep -q '"memory_percent":93'
printf '%s\n' "$critical" | grep -q '"temperature_c":90'
printf '%s\n' "$critical" | grep -q '"state":"critical"'

printf 'gpu-status tests: ok\n'
