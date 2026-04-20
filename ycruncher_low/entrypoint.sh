#!/bin/bash
tar -xf y-cruncher-v0.8.7.9547-static.tar.xz
mv -v "y-cruncher v0.8.7.9547-static/"* .

arr=( "$@" )
numRunsInContainer=${arr[0]}
runtime=${arr[1]}
mkdir -p results

# ── pre-run: capture what the container sees for CPU and memory topology ──
echo "=== CPU topology ===" > /results/topology.txt
nproc >> /results/topology.txt
cat /proc/cpuinfo | grep -E "processor|core id|physical id|cpu MHz" \
    >> /results/topology.txt

echo "=== NUMA ===" >> /results/topology.txt
cat /proc/cpuinfo | grep -c "processor" >> /results/topology.txt

echo "=== Memory ===" >> /results/topology.txt
cat /proc/meminfo | grep -E "HugePages|MemTotal|MemAvailable|Hugepagesize" \
    >> /results/topology.txt

echo "=== Scheduler ===" >> /results/topology.txt
cat /proc/schedstat >> /results/topology.txt 2>/dev/null || echo "schedstat unavailable"

# ── pre-run perf counters (if available) ──
cat /proc/self/status | grep -E "Cpus_allowed|voluntary|nonvoluntary" \
    > /results/proc_status_before.txt
cat /proc/vmstat > /results/vmstat_before.txt
# What CPU affinity mask does the container actually have?
echo "=== taskset ===" >> /results/topology.txt
taskset -p $$ >> /results/topology.txt 2>/dev/null || echo "taskset unavailable"

# Does numactl agree with /proc/cpuinfo on topology?
numactl --hardware >> /results/topology.txt 2>/dev/null || echo "numactl unavailable"
for (( i=1; i<=$numRunsInContainer; i++ )); do
    perf stat -d -o /results/perf_stat_${i}.txt -- \
        ./y-cruncher skip-warnings bench 500m -od:0 -o "results/" || \
        ./y-cruncher skip-warnings bench 500m -od:0 -o "results/"
done

# ── post-run scheduler stats ──
cat /proc/self/status | grep -E "Cpus_allowed|voluntary|nonvoluntary" \
    > /results/proc_status_after.txt
cat /proc/vmstat > /results/vmstat_after.txt

python3 output.py "$numRunsInContainer" "$runtime"
cat /results/*.csv