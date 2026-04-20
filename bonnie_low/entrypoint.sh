#!/bin/bash
arr=( "$@" )
numRunsInContainer=${arr[0]}

mkdir -p /results

# ── pre-run: capture how the filesystem looks from inside ──
mount > /results/mounts.txt
cat /proc/mounts >> /results/mounts.txt
df -Th /results >> /results/mounts.txt

# ── pre-run I/O counters ──
cat /proc/diskstats > /results/diskstats_before.txt
cat /proc/vmstat > /results/vmstat_before.txt

for (( i=1; i<=$numRunsInContainer; i++ )); do
    perf stat -d -o /results/perf_stat_${i}.txt -- \
        bonnie++ -d /results -s 16G -n 0 -m TEST -f -b \
        > /results/"$(date +%s).csv" -u root:root || \
        bonnie++ -d /results -s 16G -n 0 -m TEST -f -b \
        > /results/"$(date +%s).csv" -u root:root
done

# ── post-run I/O counters ──
cat /proc/diskstats > /results/diskstats_after.txt
cat /proc/vmstat > /results/vmstat_after.txt

# ── syscall stats if perf available ──
cat /proc/self/io > /results/proc_io.txt

cat /results/*.csv