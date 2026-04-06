#!/bin/bash

# Capture arguments BEFORE clearing them
ITERATIONS="${1:-1}"     # number of runs from main.sh
RUNTIME="${ENGINE:-runc}"

# Prevent extra args (like "cb 1 runc") from leaking into docker
set --

IMAGE_NAME="container_bootup"
PORT=8081

total_time=0

echo "Starting container boot time test..."
echo "Iterations: $ITERATIONS"
echo "Runtime: $RUNTIME"
echo "-----------------------------------"

for ((i=1; i<=ITERATIONS; i++))
do
    CONTAINER_NAME="boot-test-$i"
    echo "Run #$i"

    start_time=$(date +%s%N)

    docker run -d \
        --runtime="$RUNTIME" \
        -p $PORT:80 \
        --name "$CONTAINER_NAME" \
        "$IMAGE_NAME" > /dev/null

    # Wait for service (with timeout)
    if ! timeout 15 bash -c \
        "until curl -s http://localhost:$PORT > /dev/null; do sleep 0.1; done"
    then
        echo "Container failed to start"
        docker rm -f "$CONTAINER_NAME" > /dev/null 2>&1
        continue
    fi

    end_time=$(date +%s%N)

    duration=$(( (end_time - start_time)/1000000 ))
    echo "Startup time: ${duration} ms"

    total_time=$((total_time + duration))

    docker rm -f "$CONTAINER_NAME" > /dev/null 2>&1
    sleep 1

    echo "-----------------------------------"
done

average=$((total_time / ITERATIONS))
echo "Average startup time: ${average} ms"
