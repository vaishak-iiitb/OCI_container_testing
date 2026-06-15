# Comparative Performance Evaluation of OCI Container Runtimes

## Overview

This project presents a comparative performance evaluation of five OCI-compliant container runtimes across multiple workload categories, including:

* CPU-intensive workloads
* Memory-intensive workloads
* Disk I/O workloads
* Network workloads
* Container startup latency

The goal is to understand the performance overhead introduced by different runtime architectures and identify which runtimes are best suited for specific deployment scenarios.

## Evaluated Runtimes

### Low-Level OCI Runtimes

| Runtime        | Language | Isolation Mechanism        |
| -------------- | -------- | -------------------------- |
| runc           | Go       | Linux namespaces + cgroups |
| crun           | C        | Linux namespaces + cgroups |
| youki          | Rust     | Linux namespaces + cgroups |
| runsc (gVisor) | Go       | User-space kernel (Sentry) |

### Virtualized Runtime

| Runtime                | Isolation Mechanism                        |
| ---------------------- | ------------------------------------------ |
| Kata Containers (QEMU) | Lightweight VM with dedicated guest kernel |

---

## Runtime Architecture Comparison

### runc

Reference OCI runtime used by Docker and containerd. Provides minimal overhead and broad ecosystem support.

### crun

A lightweight C implementation of the OCI specification designed for lower startup latency and reduced memory consumption.

### youki

A Rust-based OCI runtime emphasizing memory safety and performance.

### runsc (gVisor)

Uses a userspace kernel (Sentry) to intercept syscalls and provide stronger isolation than traditional containers.

### Kata Containers

Runs containers inside lightweight virtual machines, offering VM-level isolation at the cost of increased startup overhead.

---

## Experimental Setup

### Container Constraints

All runtimes were evaluated under identical resource limits:

```bash
--cpuset-cpus=0-7
--memory=8g
--memory-swap=8g
```

### Benchmark Procedure

For every runtime-benchmark combination:

1. Container images were pre-pulled.
2. Each benchmark was executed multiple times.
3. Results were averaged across runs.
4. A cooldown period of 10 seconds was used between executions.

---

## Benchmark Suite

### Container Startup

Measures cold-start latency for launching containers.

### STREAM

Evaluates sustainable memory bandwidth using:

* Copy
* Scale
* Add
* Triad

### Sysbench CPU

Computes large prime numbers to evaluate CPU performance.

### Sysbench Memory

Measures memory throughput and memory operation performance.

### y-cruncher

Computes π to 500 million digits, stressing:

* Multi-threaded CPU performance
* Memory bandwidth
* FFT operations

### Bonnie++

Measures filesystem performance:

* Sequential writes
* Rewrites
* Sequential reads

### iPerf3

Evaluates:

* TCP throughput
* UDP throughput
* Jitter
* Packet loss

---
### Key Findings

* Low-level runtimes achieved near-native network performance.
* gVisor's userspace networking stack significantly reduced throughput.
* Kata introduced additional networking overhead through virtio-net virtualization.

---

## Security and Isolation Comparison

| Feature                 | runc / crun / youki | runsc (gVisor) | Kata Containers |
| ----------------------- | ------------------- | -------------- | --------------- |
| Host Kernel Shared      | Yes                 | No             | No              |
| Kernel Version Exposure | Yes                 | Virtualized    | Hidden          |
| Kernel Modules Visible  | Yes                 | No             | No              |
| Isolation Level         | Low                 | Medium         | High            |

### Isolation Ranking

1. Kata Containers (Highest)
2. gVisor / runsc
3. runc / crun / youki

---

# Conclusions

The results demonstrate a clear trade-off between performance and isolation.

### Best for Performance

* **crun** – fastest startup latency
* **runc** – strongest overall performance
* **youki** – promising Rust-based alternative

### Best for Security

* **Kata Containers** – strongest isolation through hardware virtualization
* **gVisor (runsc)** – strong sandboxing with moderate overhead

Ultimately, there is no universally optimal runtime. Runtime selection should be driven by workload requirements, performance goals, and security constraints.
