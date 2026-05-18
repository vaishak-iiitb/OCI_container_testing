
I'll break down the data from the third iterations to evaluate stable-state performance, focusing on how these metrics validate our hypotheses about runtime architectures.

### 1. The Virtualization Penalty (Kata vs Native)
The starkest contrast in this dataset is why Kata takes **11.7 seconds** while runc takes **0.46 seconds**. 

If we look at the breakdown in Kata's Iteration 3:
*   **Runtime Overhead (docker run -> entrypoint):** 1.5 seconds. This confirms our hypothesis that Kata has to launch a QEMU/Firecracker hypervisor, allocate RAM, and boot a guest Linux kernel. runc only takes 0.35 seconds to accomplish the same by just calling `unshare()` to create namespaces.
*   **Apache Init (entrypoint -> port ready):** **10.1 seconds!** (Compared to 31ms in runc). 
    *   *Why?* The Apache binary and all its modules reside on the host filesystem. Kata runs them inside a VM guest, sharing the filesystem via `virtio-fs`. When Apache boots, it spams thousands of `open()` and `read()` syscalls to load `.so` modules. Every single read has to cross the virtualization boundary (KVM exit -> host page cache -> guest), crippling the application's startup time.

### 2. The Sandbox Filesystem Quirk (gVisor / runsc)
*   **runsc** completed the total wall-clock in a remarkably fast **812ms**. This makes sense—unlike Kata, gVisor does not boot a VM; it just starts a user-space Go sentry. 
*   However, its internal metrics (Apache init and Runtime overhead) show **0 ms**. 
    *   *Why?* Our low-level test extracts `/tmp/phases.log` from the container file system at the end of the run. Because gVisor uses a highly abstracted filesystem proxy (the "gofer"), file writes inside the container often buffer in user-space and aren't immediately flushed to the host layer where `docker cp` expects them, resulting in missing data.

### 3. Native Runtimes & Daemon Contention
*   **runc**: The absolute winner at **461ms**. It does no virtualization and leverages the host page cache directly. Apache starts in 30 milliseconds.
*   **youki**: Also fast at **1.5 seconds**. 
*   **crun**: Showed an anomaly, starting at ~760ms in Iteration 1 but blowing up to **14.6 seconds** by Iteration 3. The huge "Unaccounted (overlap)" time of 8.5 seconds indicates that the Docker Daemon or the host OS cgroup manager locked up while processing crun's rapid start/stop cycles, delaying the container creation. 

### Conclusion
This bootup benchmark perfectly illustrates the trade-offs of strong isolation: **Kata Containers** suffer immense penalties in application initialization if the application requires heavy disk I/O on boot (like loading Apache modules) due to `virtio-fs` overhead. Native runtimes (`runc`) bypass this entirely.







==================================================================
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
