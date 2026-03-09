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

    # CPU Test
    sysbench cpu \
        --cpu-max-prime=20000000 \
        --threads=2 \
        --events=10 \
        --time=0 run > "$cpu_file"
    
    sleep 10

    # Memory Test
    sysbench memory run > "$mem_file"

    x=$(( x + 1 ))
done

# Optional: merge results (adjust script accordingly)
python3 mergeCSV.py "$numIterations" "$runtime"

# Print CSV outputs if any
cat results/*.csv 2>/dev/null