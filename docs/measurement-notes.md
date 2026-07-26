# Measurement notes

This utility samples two sysfs surfaces exposed by the active Linux GPU driver. The notes below record the assumptions used by the threshold logic.

## Memory counters

`mem_info_vram_used` and `mem_info_vram_total` are read as byte counts. The percentage is integer arithmetic: `used * 100 / total`. This avoids floating point and keeps the shell implementation portable across the bash versions commonly installed on inference hosts.

The counters describe VRAM reserved by the driver, not necessarily resident model weights. A process may hold allocations that are not reflected immediately, and some drivers expose only a subset of their memory accounting.

## Temperature input

`hwmon/hwmon*/temp1_input` is reported in millidegrees Celsius. The sampler takes the first readable file in lexical order and converts it to whole degrees with integer division. Fractional degrees are discarded because the threshold comparison is intentionally coarse.

A missing temperature file is not an error. Integrated GPUs and virtualised devices may omit hwmon entries, and the memory state remains useful on its own.

## Threshold policy

Thresholds are flat YAML integers loaded before sampling. Warning and critical values must be ordered; the loader rejects equal or inverted pairs. State precedence is critical, then warning, then ok. When temperature is unavailable, the combined state follows memory only.

## Sampling interval

The continuous mode sleeps for `poll_interval_seconds` after each complete pass. Sampling is synchronous: slow sysfs reads delay the next pass. For a small number of local cards this is sufficient, and it avoids background process management.

## Known limits

The tool does not read utilisation, power, fan speed, or ECC state. It does not identify the vendor beyond the DRM card path. It also does not attempt to reconcile multiple hwmon devices that may report different sensors.
