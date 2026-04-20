#!/bin/bash

gcc -O2 stream.c -o stream
mkdir -p results

numInstances=$1
runtime=$2

# ── pre-run: capture memory and CPU topology from inside container ──
cat /proc/meminfo | grep -E \
    "MemTotal|MemAvailable|HugePages_Total|HugePages_Free|Hugepagesize|MemFree|Cached|SwapTotal" \
    > results/meminfo.txt

cat /proc/cpuinfo | grep -E \
    "processor|core id|physical id|cpu MHz|cache size" \
    > results/cpuinfo.txt

# CPU affinity mask — confirms cpuset honoured
taskset -p $$ > results/affinity.txt 2>/dev/null || echo "taskset unavailable" \
    > results/affinity.txt

# NUMA topology if available
numactl --hardware > results/numa.txt 2>/dev/null || echo "numactl unavailable" \
    > results/numa.txt

# Clock resolution test — quantifies what STREAM's clock warning means
python3 -c "
import time, statistics
samples = [time.clock_gettime_ns(time.CLOCK_MONOTONIC) for _ in range(1000)]
deltas = [samples[i+1]-samples[i] for i in range(999) if samples[i+1]!=samples[i]]
print('min_delta_ns:', min(deltas))
print('median_delta_ns:', statistics.median(deltas))
" > results/clock_resolution.txt 2>/dev/null || echo "python3 unavailable" \
    > results/clock_resolution.txt

cat /proc/vmstat > results/vmstat_before.txt
i=1
while [ $i -le $numInstances ]; do
    echo "Running instance $i for $runtime"

    # ── capture context switches before each run ──
    grep -E "voluntary|nonvoluntary" /proc/self/status \
        > results/ctxsw_before_${i}.txt

    perf stat -d -o results/perf_stat_${i}.txt -- \
        ./stream > results/"$(date +%s)_$i.csv" || \
        ./stream > results/"$(date +%s)_$i.csv"

    # ── capture context switches after each run ──
    grep -E "voluntary|nonvoluntary" /proc/self/status \
        > results/ctxsw_after_${i}.txt

    i=$((i + 1))
done
cat /proc/vmstat > results/vmstat_after.txt

wait
echo "All runs complete!"

cat results/*.csv > results/combined.csv
cat results/combined.csv