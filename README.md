# gpu-status-sysfs

Read GPU memory and temperature from Linux sysfs and compare them with thresholds from a small YAML file. The utility is a shell-only local monitor for workstations and single-node inference hosts; it does not use vendor libraries or network services.

## Quick start

```sh
git clone https://github.com/ctractor77/gpu-status-sysfs.git
cd gpu-status-sysfs
./bin/gpu-status --config config/gpu-status.yml --once
```

The default table reports one row per DRM card:

```text
CARD      USED_MIB  TOTAL_MIB   MEM%  TEMP_C  STATE
card0         8124      16384     49      67  ok
card1        15200      16384     92      83  critical
```

Run continuously with the configured interval:

```sh
./bin/gpu-status --config config/gpu-status.yml
```

## How it works

The sampler walks `/sys/class/drm/card[0-9]*/device` and reads `mem_info_vram_used` and `mem_info_vram_total`. Temperature comes from the first readable `hwmon/hwmon*/temp1_input` file below the device directory. Values in sysfs are bytes and millidegrees Celsius; the output converts them to MiB and whole degrees.

A card is skipped when either memory file is absent or not a non-negative integer. Missing temperature input is reported as `-` and does not prevent memory reporting. State is `ok`, `warning`, or `critical`, with critical taking precedence when memory and temperature disagree.

## Configuration

The config file is flat YAML with integer values:

```yaml
memory_warn_percent: 80
memory_crit_percent: 92
temp_warn_c: 75
temp_crit_c: 88
poll_interval_seconds: 5
format: table
```

| Key | Default | Meaning |
| --- | --- | --- |
| `memory_warn_percent` | `80` | memory warning threshold |
| `memory_crit_percent` | `92` | memory critical threshold |
| `temp_warn_c` | `75` | temperature warning threshold |
| `temp_crit_c` | `88` | temperature critical threshold |
| `poll_interval_seconds` | `5` | delay between samples |
| `format` | `table` | `table` or `json` |

Command-line flags override the config path, sysfs root, and output format. Use `--help` for the complete list.

## Output format

`--format json` prints one JSON object per card per sample. The `temperature_c` field is `null` when no hwmon input is readable. Exit status is `0` when at least one card is sampled and `2` for usage, config, or sysfs-root errors.

## Project layout

- `bin/gpu-status` entry point and argument handling
- `lib/gpu_status.sh` config loading, sysfs readers, threshold logic
- `config/gpu-status.yml` default thresholds
- `tests/run-tests.sh` fixture-driven checks
- `docs/measurement-notes.md` notes on units and sampling

## Development and tests

```sh
./tests/run-tests.sh
```

The test runner creates a temporary DRM tree, writes synthetic memory and temperature files, and checks table and JSON output. No root access is required.

## Limitations and license

The tool depends on Linux sysfs layouts exposed by the active driver. Memory counters may be absent on some integrated GPUs, and fan or power data is outside scope. MIT licensed; see `LICENSE`.
