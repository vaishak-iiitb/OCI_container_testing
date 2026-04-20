#!/bin/bash

mkdir -p results

numIterations=$1
runtime=$2
echo runtime: $runtime
echo numIterations: $numIterations

x=1
while [ "$x" -le $numIterations ]
do
    timestamp=$(date +%s)

    cpu_file="results/CPU_${timestamp}_${runtime}.prof"
    mem_file="results/MEM_${timestamp}_${runtime}.prof"

    # Capture pre-run state
    cat /proc/vmstat > "results/vmstat_before_${timestamp}_${runtime}.txt"
    cat /proc/schedstat > "results/schedstat_before_${timestamp}_${runtime}.txt" 2>/dev/null || true

    # CPU Test with perf stat
    perf stat -d -o "results/perf_cpu_${timestamp}_${runtime}.txt" -- \
        sysbench cpu \
        --cpu-max-prime=20000000 \
        --threads=2 \
        --events=10 \
        --time=0 run > "$cpu_file" || \
        # Fallback if perf isn't supported
        sysbench cpu --cpu-max-prime=20000000 --threads=2 --events=10 --time=0 run > "$cpu_file"
    
    sleep 2

    # Memory Test with perf stat
    perf stat -d -o "results/perf_mem_${timestamp}_${runtime}.txt" -- \
        sysbench memory run > "$mem_file" || \
        # Fallback if perf isn't supported
        sysbench memory run > "$mem_file"

    # Capture post-run state
    cat /proc/vmstat > "results/vmstat_after_${timestamp}_${runtime}.txt"
    cat /proc/schedstat > "results/schedstat_after_${timestamp}_${runtime}.txt" 2>/dev/null || true

    x=$(( x + 1 ))
done

# Optional: merge results (adjust script accordingly)
python3 mergeCSV.py "$numIterations" "$runtime"

# Print CSV outputs if any
cat results/*.csv 2>/dev/null