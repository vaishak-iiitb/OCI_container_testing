#!/bin/bash

# Build the stream executable
gcc -O stream.c -o stream

# Create results directory
mkdir -p results

numInstances=$1
runtime=$2

i=1
while [ $i -le $numInstances ]
do
    echo "Running instance $i for $runtime"

    ./stream > results/"$(date +%s)_$i.csv"

    i=$((i + 1))
done

# Wait for all background jobs to finish
wait

echo "All runs complete!"

# Combine results
cat results/*.csv > results/combined.csv

cat results/combined.csv