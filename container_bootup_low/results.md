# Container startup results

Each runtime was started three times on 30 April 2026. Total time runs from just before `docker run` until Apache answers its first HTTP request. The table shows the third run.

| Runtime | Total | Runtime overhead | Apache init |
| ------- | ----- | ---------------- | ----------- |
| runc    | 461 ms | 359 ms | 31 ms |
| runsc   | 812 ms | not recorded | not recorded |
| youki   | 1,593 ms | 748 ms | 21 ms |
| Kata    | 11,788 ms | 1,504 ms | 10,188 ms |
| crun    | 14,638 ms | 6,070 ms | 62 ms |

Runtime overhead is the time from `docker run` to the container entrypoint. Apache init is the time from the entrypoint to port 80 being open. The two do not add up to the total because some time falls outside both.

## Kata

Kata took about 26 times as long as runc. Booting the VM explains only part of that: 1.5 s went to runtime overhead and 10.2 s to Apache starting up inside the guest.

The likely cause is the shared filesystem. Apache loads many modules at startup, and under Kata each file access goes from the guest to the host. We did not measure virtio-fs directly, so this still needs to be checked.

## runsc (gVisor)

Total time fell over the three runs, from 1,610 ms to 1,213 ms to 812 ms. The 0 ms phase values in the log are missing data, not real timings: `phases.log` could not be copied out of the container. The file may not have been visible to `docker cp` through gVisor's filesystem layer.

## runc, crun and youki

- runc took 628, 1,046 and 461 ms.
- youki took 7,499, 526 and 1,593 ms. Its slow first run had 6,996 ms outside the two measured phases.
- crun got slower each time: 764, 8,019 and 14,638 ms. In the last run, 8,506 ms fell outside the measured phases.

Apache init stayed between 21 and 62 ms for all three, so the delays came from outside the container. Contention in the Docker daemon or cgroup setup is possible, but these logs do not show the cause. With only three runs and this much variation, the crun and youki numbers should not be used to rank them.

## Summary

runc was the fastest and most consistent. Kata was slow every time, mostly because of Apache startup in the guest. The crun and youki tests need more runs on an idle host.

## Raw output

```text
Runtime: runc
==================================================================
[2026-04-30 08:54:01] [INFO] [Runtime=runc] [Benchmark=cb] [Iteration=1/3]
[2026-04-30 08:54:01] [INFO] Running cb (runtime=runc)
[2026-04-30 08:54:01] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: runc
-----------------------------------
Run #1
  Total wall-clock:    628 ms
  Runtime overhead:    466 ms  (docker run → entrypoint)
  Apache init:         21 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/runc/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               628 ms
Runtime overhead:            466 ms
Apache init:                 21 ms
Unaccounted (overlap):       141 ms

Full instrument data: ./cb_instrument/runc/
[2026-04-30 08:54:04] [INFO] Cooling down (10s)
[2026-04-30 08:54:14] [INFO] [Runtime=runc] [Benchmark=cb] [Iteration=2/3]
[2026-04-30 08:54:14] [INFO] Running cb (runtime=runc)
[2026-04-30 08:54:14] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: runc
-----------------------------------
Run #1
  Total wall-clock:    1046 ms
  Runtime overhead:    640 ms  (docker run → entrypoint)
  Apache init:         25 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/runc/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               1046 ms
Runtime overhead:            640 ms
Apache init:                 25 ms
Unaccounted (overlap):       381 ms

Full instrument data: ./cb_instrument/runc/
[2026-04-30 08:54:18] [INFO] Cooling down (10s)
[2026-04-30 08:54:28] [INFO] [Runtime=runc] [Benchmark=cb] [Iteration=3/3]
[2026-04-30 08:54:28] [INFO] Running cb (runtime=runc)
[2026-04-30 08:54:28] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: runc
-----------------------------------
Run #1
  Total wall-clock:    461 ms
  Runtime overhead:    359 ms  (docker run → entrypoint)
  Apache init:         31 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/runc/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               461 ms
Runtime overhead:            359 ms
Apache init:                 31 ms
Unaccounted (overlap):       71 ms

Full instrument data: ./cb_instrument/runc/

==================================================================
Runtime: crun
==================================================================
[2026-04-30 08:54:30] [INFO] [Runtime=crun] [Benchmark=cb] [Iteration=1/3]
[2026-04-30 08:54:30] [INFO] Running cb (runtime=crun)
[2026-04-30 08:54:30] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: crun
-----------------------------------
Run #1
  Total wall-clock:    764 ms
  Runtime overhead:    523 ms  (docker run → entrypoint)
  Apache init:         38 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/crun/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               764 ms
Runtime overhead:            523 ms
Apache init:                 38 ms
Unaccounted (overlap):       203 ms

Full instrument data: ./cb_instrument/crun/
[2026-04-30 08:54:33] [INFO] Cooling down (10s)
[2026-04-30 08:54:43] [INFO] [Runtime=crun] [Benchmark=cb] [Iteration=2/3]
[2026-04-30 08:54:43] [INFO] Running cb (runtime=crun)
[2026-04-30 08:54:43] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: crun
-----------------------------------
Run #1
  Total wall-clock:    8019 ms
  Runtime overhead:    4988 ms  (docker run → entrypoint)
  Apache init:         28 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/crun/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               8019 ms
Runtime overhead:            4988 ms
Apache init:                 28 ms
Unaccounted (overlap):       3003 ms

Full instrument data: ./cb_instrument/crun/
[2026-04-30 08:54:53] [INFO] Cooling down (10s)
[2026-04-30 08:55:03] [INFO] [Runtime=crun] [Benchmark=cb] [Iteration=3/3]
[2026-04-30 08:55:03] [INFO] Running cb (runtime=crun)
[2026-04-30 08:55:03] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: crun
-----------------------------------
Run #1
  Total wall-clock:    14638 ms
  Runtime overhead:    6070 ms  (docker run → entrypoint)
  Apache init:         62 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/crun/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               14638 ms
Runtime overhead:            6070 ms
Apache init:                 62 ms
Unaccounted (overlap):       8506 ms

Full instrument data: ./cb_instrument/crun/

==================================================================
Runtime: youki
==================================================================
[2026-04-30 08:55:27] [INFO] [Runtime=youki] [Benchmark=cb] [Iteration=1/3]
[2026-04-30 08:55:27] [INFO] Running cb (runtime=youki)
[2026-04-30 08:55:27] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: youki
-----------------------------------
Run #1
  Total wall-clock:    7499 ms
  Runtime overhead:    482 ms  (docker run → entrypoint)
  Apache init:         21 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/youki/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               7499 ms
Runtime overhead:            482 ms
Apache init:                 21 ms
Unaccounted (overlap):       6996 ms

Full instrument data: ./cb_instrument/youki/
[2026-04-30 08:55:36] [INFO] Cooling down (10s)
[2026-04-30 08:55:47] [INFO] [Runtime=youki] [Benchmark=cb] [Iteration=2/3]
[2026-04-30 08:55:47] [INFO] Running cb (runtime=youki)
[2026-04-30 08:55:47] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: youki
-----------------------------------
Run #1
  Total wall-clock:    526 ms
  Runtime overhead:    417 ms  (docker run → entrypoint)
  Apache init:         27 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/youki/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               526 ms
Runtime overhead:            417 ms
Apache init:                 27 ms
Unaccounted (overlap):       82 ms

Full instrument data: ./cb_instrument/youki/
[2026-04-30 08:55:49] [INFO] Cooling down (10s)
[2026-04-30 08:55:59] [INFO] [Runtime=youki] [Benchmark=cb] [Iteration=3/3]
[2026-04-30 08:55:59] [INFO] Running cb (runtime=youki)
[2026-04-30 08:55:59] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: youki
-----------------------------------
Run #1
  Total wall-clock:    1593 ms
  Runtime overhead:    748 ms  (docker run → entrypoint)
  Apache init:         21 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/youki/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               1593 ms
Runtime overhead:            748 ms
Apache init:                 21 ms
Unaccounted (overlap):       824 ms

Full instrument data: ./cb_instrument/youki/

==================================================================
Runtime: runsc
==================================================================
[2026-04-30 08:56:02] [INFO] [Runtime=runsc] [Benchmark=cb] [Iteration=1/3]
[2026-04-30 08:56:02] [INFO] Running cb (runtime=runsc)
[2026-04-30 08:56:02] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: runsc
-----------------------------------
Run #1
  Total wall-clock:    1610 ms
  Runtime overhead:    0 ms  (docker run → entrypoint)
  Apache init:         0 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/runsc/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               1610 ms
Runtime overhead:            0 ms
Apache init:                 0 ms
Unaccounted (overlap):       1610 ms

Full instrument data: ./cb_instrument/runsc/
[2026-04-30 08:56:06] [INFO] Cooling down (10s)
[2026-04-30 08:56:16] [INFO] [Runtime=runsc] [Benchmark=cb] [Iteration=2/3]
[2026-04-30 08:56:16] [INFO] Running cb (runtime=runsc)
[2026-04-30 08:56:16] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: runsc
-----------------------------------
Run #1
  Total wall-clock:    1213 ms
  Runtime overhead:    0 ms  (docker run → entrypoint)
  Apache init:         0 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/runsc/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               1213 ms
Runtime overhead:            0 ms
Apache init:                 0 ms
Unaccounted (overlap):       1213 ms

Full instrument data: ./cb_instrument/runsc/
[2026-04-30 08:56:20] [INFO] Cooling down (10s)
[2026-04-30 08:56:30] [INFO] [Runtime=runsc] [Benchmark=cb] [Iteration=3/3]
[2026-04-30 08:56:30] [INFO] Running cb (runtime=runsc)
[2026-04-30 08:56:30] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: runsc
-----------------------------------
Run #1
  Total wall-clock:    812 ms
  Runtime overhead:    0 ms  (docker run → entrypoint)
  Apache init:         0 ms        (entrypoint → port ready)
  Events create→start: 0 ms
  Instrument dir:      ./cb_instrument/runsc/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               812 ms
Runtime overhead:            0 ms
Apache init:                 0 ms
Unaccounted (overlap):       812 ms

Full instrument data: ./cb_instrument/runsc/

==================================================================
Runtime: io.containerd.kata.v2
==================================================================
[2026-04-30 08:56:33] [INFO] [Runtime=io.containerd.kata.v2] [Benchmark=cb] [Iteration=1/3]
[2026-04-30 08:56:33] [INFO] Running cb (runtime=io.containerd.kata.v2)
[2026-04-30 08:56:33] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: io.containerd.kata.v2
-----------------------------------
Run #1
  Total wall-clock:    12705 ms
  Runtime overhead:    2526 ms  (docker run → entrypoint)
  Apache init:         10207 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/io.containerd.kata.v2/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               12705 ms
Runtime overhead:            2526 ms
Apache init:                 10207 ms
Unaccounted (overlap):       -28 ms

Full instrument data: ./cb_instrument/io.containerd.kata.v2/
[2026-04-30 08:56:48] [INFO] Cooling down (10s)
[2026-04-30 08:56:58] [INFO] [Runtime=io.containerd.kata.v2] [Benchmark=cb] [Iteration=2/3]
[2026-04-30 08:56:58] [INFO] Running cb (runtime=io.containerd.kata.v2)
[2026-04-30 08:56:58] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: io.containerd.kata.v2
-----------------------------------
Run #1
  Total wall-clock:    11927 ms
  Runtime overhead:    1541 ms  (docker run → entrypoint)
  Apache init:         10142 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/io.containerd.kata.v2/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               11927 ms
Runtime overhead:            1541 ms
Apache init:                 10142 ms
Unaccounted (overlap):       244 ms

Full instrument data: ./cb_instrument/io.containerd.kata.v2/
[2026-04-30 08:57:12] [INFO] Cooling down (10s)
[2026-04-30 08:57:22] [INFO] [Runtime=io.containerd.kata.v2] [Benchmark=cb] [Iteration=3/3]
[2026-04-30 08:57:22] [INFO] Running cb (runtime=io.containerd.kata.v2)
[2026-04-30 08:57:22] [INFO] Running container bootup benchmark
Starting container boot time test...
Iterations: 1
Runtime: io.containerd.kata.v2
-----------------------------------
Run #1
  Total wall-clock:    11788 ms
  Runtime overhead:    1504 ms  (docker run → entrypoint)
  Apache init:         10188 ms        (entrypoint → port ready)
  Events create→start: 1000 ms
  Instrument dir:      ./cb_instrument/io.containerd.kata.v2/run_1/
-----------------------------------

=== Averages over 1 iteration(s) ===
Total startup:               11788 ms
Runtime overhead:            1504 ms
Apache init:                 10188 ms
Unaccounted (overlap):       96 ms

Full instrument data: ./cb_instrument/io.containerd.kata.v2/

==================================================================
Cleanup
==================================================================

==================================================================
Suite Completed
==================================================================
```
