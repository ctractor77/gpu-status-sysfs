#!/usr/bin/env bash
# Shared helpers for sysfs GPU sampling.

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

die() {
  printf 'gpu-status: %s\n' "$1" >&2
  exit 2
}

is_uint() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
    *) return 0 ;;
  esac
}

load_config() {
  local path="$1"
  local line key value seen=0
  [ -r "$path" ] || die "cannot read config: $path"

  MEMORY_WARN_PERCENT=80
  MEMORY_CRIT_PERCENT=92
  TEMP_WARN_C=75
  TEMP_CRIT_C=88
  POLL_INTERVAL_SECONDS=5
  FORMAT=table

  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(trim "$line")"
    [ -n "$line" ] || continue
    case "$line" in
      *:*) ;;
      *) die "invalid config line: $line" ;;
    esac
    key="$(trim "${line%%:*}")"
    value="$(trim "${line#*:}")"
    case "$key" in
      memory_warn_percent) MEMORY_WARN_PERCENT="$value" ;;
      memory_crit_percent) MEMORY_CRIT_PERCENT="$value" ;;
      temp_warn_c) TEMP_WARN_C="$value" ;;
      temp_crit_c) TEMP_CRIT_C="$value" ;;
      poll_interval_seconds) POLL_INTERVAL_SECONDS="$value" ;;
      format) FORMAT="$value" ;;
      *) die "unknown config key: $key" ;;
    esac
    seen=1
  done < "$path"

  [ "$seen" -eq 1 ] || die "config is empty: $path"
  for value in "$MEMORY_WARN_PERCENT" "$MEMORY_CRIT_PERCENT" "$TEMP_WARN_C" "$TEMP_CRIT_C" "$POLL_INTERVAL_SECONDS"; do
    is_uint "$value" || die "config values must be non-negative integers"
  done
  [ "$MEMORY_WARN_PERCENT" -lt "$MEMORY_CRIT_PERCENT" ] || die "memory warn must be below critical"
  [ "$TEMP_WARN_C" -lt "$TEMP_CRIT_C" ] || die "temperature warn must be below critical"
  case "$FORMAT" in
    table|json) ;;
    *) die "format must be table or json" ;;
  esac
}

read_uint_file() {
  local path="$1"
  local raw
  [ -r "$path" ] || return 1
  raw="$(tr -d '[:space:]' < "$path")"
  is_uint "$raw" || return 1
  printf '%s' "$raw"
}

first_temp_input() {
  local device_dir="$1"
  local candidate
  for candidate in "$device_dir"/hwmon/hwmon*/temp1_input; do
    [ -r "$candidate" ] || continue
    printf '%s' "$candidate"
    return 0
  done
  return 1
}

memory_status() {
  local percent="$1"
  if [ "$percent" -ge "$MEMORY_CRIT_PERCENT" ]; then
    printf 'critical'
  elif [ "$percent" -ge "$MEMORY_WARN_PERCENT" ]; then
    printf 'warning'
  else
    printf 'ok'
  fi
}

temperature_status() {
  local celsius="$1"
  if [ "$celsius" -ge "$TEMP_CRIT_C" ]; then
    printf 'critical'
  elif [ "$celsius" -ge "$TEMP_WARN_C" ]; then
    printf 'warning'
  else
    printf 'ok'
  fi
}

combine_status() {
  local memory_state="$1"
  local temp_state="$2"
  if [ "$memory_state" = critical ] || [ "$temp_state" = critical ]; then
    printf 'critical'
  elif [ "$memory_state" = warning ] || [ "$temp_state" = warning ]; then
    printf 'warning'
  else
    printf 'ok'
  fi
}
