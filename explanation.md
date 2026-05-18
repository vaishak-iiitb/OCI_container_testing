# OCI Runtimes Benchmark Details & Explanation

This document maps high-level benchmark observations to low-level metric validations. For each benchmark, we form a hypothesis regarding how different runtimes (runc, crun, youki, runsc, kata) will perform and explain exactly which low-level analytic proves that hypothesis.

## 1. OCI Runtimes Architectures

1.  **runc / crun / youki (Native Linux Containers):**
    These use native Linux Namespaces and Cgroups. The containerized process is just a host process with restricted visibility.
    *   **Hypothesis:** Identical or near-identical performance to bare metal across all tests. `crun` and `youki` will only differ from `runc` in startup efficiency (bootup tests).

2.  **runsc (gVisor by Google):**
    A "Sandbox" runtime that intercepts all application system calls and processes them in a user-space Go application.
    *   **Hypothesis:** Very fast for pure compute (which stays in user-space), but massively penalized for I/O and networking due to the context switch penalty of intercepting system calls.

3.  **io.containerd.kata.v2 (Kata Containers):**
    A Virtual Machine runtime. It launches a literal VM (QEMU/Firecracker) with its own guest Linux kernel.
    *   **Hypothesis:** Huge boot time penalty and memory overhead. Compute is native (KVM), but disk and networking suffer from virtualization overhead (virtio boundary crossing).

---

## 2. Benchmark Case-by-Case Breakdown

### Benchmark 1: `ycruncher_low` & `stream_low` (Compute & Memory Intensity)
*   **High-Level Observation:** All runtimes (including Kata and gVisor) perform almost identically in terms of time-to-completion, Pi digits computed, and Memory Bandwidth.
*   **Hypothesis:** Because Y-Cruncher and STREAM are pure user-space applications. They execute raw CPU instructions (AVX vectors) and access RAM without needing to ask the kernel for help (no system calls). Neither gVisor's sentry nor Kata's hypervisor need to intervene.
*   **How Low-Level Analysis Confirms This:**
    *   **`perf stat` (Instructions & LLC Cache Misses):** The `perf` output will show the exact same Instructions Per Cycle (IPC) and Last Level Cache (LLC) misses across all runtimes, proving the CPU is executing identically regardless of isolation barriers.
    *   **[/proc/self/status](file:///proc/self/status) (Context Switches):** You will see near-zero non-voluntary context switches, proving the runtimes are not interrupting the math operations.

### Benchmark 2: `bonnie_low` (Disk I/O Intensity)
*   **High-Level Observation:** `bonnie++` shows high IOPS on `runc/crun/youki`, drastically lower IOPS on `kata`, and exceptionally poor IOPS on `runsc` (gVisor).
*   **Hypothesis:** `runc` writes straight to the host page cache. `kata` has to serialize data across a `virtio-fs` or `9p` boundary. `runsc` has to intercept every single `write()` syscall, pass it to the "gofer" process, which then executes it on the host, causing massive syscall overhead.
*   **How Low-Level Analysis Confirms This:**
    *   **`perf stat`:** The instruction count will be vastly higher in gVisor to accomplish the same amount of disk writes due to the interception logic.
    *   **[/proc/vmstat](file:///proc/vmstat) (Page Faults & Page Ins/Outs):** In `runc`, you will see massive host page-cache utilization. In `runsc` or `kata`, the host `vmstat` will show different caching behavior since the guest OS or Sentry manages memory differently, proving the barrier prevents zero-copy I/O.

### Benchmark 3: `sysbench_low` (General Scheduler Stress)
*   **High-Level Observation:** While compute performance is similar, variance and latencies occasionally spike on Kata or gVisor compared to runc.
*   **Hypothesis:** Virtual Machines and user-space kernels have their own background threads that must be scheduled by the host OS. This contention slightly delays container threads.
*   **How Low-Level Analysis Confirms This:**
    *   **[/proc/schedstat](file:///proc/schedstat):** Comparing the `time_wait` metric (time spent on the run-queue waiting for CPU) will show higher wait times for `kata` and `runsc`, proving scheduler contention.
    *   **`perf stat` (CPU Migrations):** Will show if the threads are bouncing between cores more frequently due to the hypervisor threads taking precedence.

### Benchmark 4: `net_curl_low` (Network Latency)
*   **High-Level Observation:** Total `curl` latency to connect is noticeably higher in `runsc` and slightly higher in `kata`.
*   **Hypothesis:** `runsc` utilizes a Go-based reimplementation of the TCP/IP stack ("netstack") instead of the host Linux network stack, which is safer but slower at processing TCP Handshakes. `kata` uses a virtualized NIC resulting in exit overhead.
*   **How Low-Level Analysis Confirms This:**
    *   **`ss -s` (Socket Stats):** Comparing the TCP connection states will reveal the difference in how quickly connections hit `TIME_WAIT` or `ESTAB`.
    *   **[/proc/net/softnet_stat](file:///proc/net/softnet_stat):** If `kata` forces packets into a virtio queue, you may see different drop or squeeze stats compared to native `veth` pairs used by `runc`.

### Benchmark 5: `container_bootup_low` (Lifecycle Efficiency)
*   **High-Level Observation:** `crun` and `youki` boot immediately. `runc` follows closely. `runsc` takes slightly longer. `kata` takes exceptionally long (often > 1 second).
*   **Hypothesis:** Creating Linux namespaces (runc/crun/youki) requires just a few fast syscalls (`clone`, `unshare`). Launching Kata requires spawning a QEMU process, allocating virtual RAM, and booting a guest Linux kernel.
*   **How Low-Level Analysis Confirms This:**
    *   **`strace -c` on Docker Run:** This will prove the hypothesis by showing the system calls. For `runc`/`crun`, you will see raw `clone3` or `unshare` calls. For `kata`, you will see massive numbers of `ioctl` (KVM instructions) and `mmap` calls (allocating VM memory). 
    *   **Host [/proc/vmstat](file:///proc/vmstat):** Shows a massive spike in memory allocation (page faults / free pages dropping) in the exact window Kata spins up, proving the runtime is loading a heavy guest kernel.
    *   **`phases.log` (Internal timestamps):** Proves that the "Apache Init" time is consistent, meaning the delay strictly occurs in the "Runtime Overhead" phase (Docker starting -> container entrypoint).
