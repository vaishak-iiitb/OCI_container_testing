#!/bin/bash
# boot.sh — container bootup benchmark with uniform low-level instrumentation.
#
# Instruments collected per run (same method for every runtime):
#   phases.log   — ENTRYPOINT and PORT_READY timestamps from inside the container
#   events.log   — docker lifecycle events (create, start timestamps)
#   strace.txt   — syscall frequency/time table for the docker run call
#   procstatus/  — /proc/<pid>/status snapshots sampled every 50 ms during startup
#
# All outputs land in: ./cb_instrument/<RUNTIME>/<run_N>/

ITERATIONS="${1:-1}"
RUNTIME="${ENGINE:-runc}"
set --

IMAGE_NAME="container_bootup_low"
PORT=8081
INSTRUMENT_BASE="./cb_instrument"

total_time=0
total_runtime_overhead=0
total_apache_init=0

echo "Starting container boot time test..."
echo "Iterations: $ITERATIONS"
echo "Runtime: $RUNTIME"
echo "-----------------------------------"

for ((i=1; i<=ITERATIONS; i++)); do
    CONTAINER_NAME="boot-test-$i"
    OUT_DIR="${INSTRUMENT_BASE}/${RUNTIME}/run_${i}"
    mkdir -p "$OUT_DIR/procstatus"
    echo "Run #$i"

    # ── 1. docker events capture (runs in background, filtered by container name) ──
    docker events \
        --format '{{.Time}} {{.Action}}' \
        --filter "container=${CONTAINER_NAME}" \
        > "${OUT_DIR}/events.log" &
    EVENTS_PID=$!

    # ── 2. wall-clock start ──
    start_time=$(date +%s%N)
    cat /proc/vmstat > "${OUT_DIR}/vmstat_before.txt"

    # ── 3. docker run wrapped with strace -c (counts syscalls made by docker cli) ──
    strace -c -o "${OUT_DIR}/strace.txt" \
        docker run -d \
            --runtime="$RUNTIME" \
            -p $PORT:80 \
            --name "$CONTAINER_NAME" \
            "$IMAGE_NAME" > /dev/null
    cat /proc/vmstat > "${OUT_DIR}/vmstat_after.txt"

    # ── 4. poll /proc/<pid>/status during startup (50 ms interval) ──
    CONTAINER_PID=$(docker inspect "$CONTAINER_NAME" --format '{{.State.Pid}}' 2>/dev/null)
    SNAP=0
    (
        while true; do
            if [ -f "/proc/${CONTAINER_PID}/status" ]; then
                {
                    echo "=== snapshot_${SNAP} $(date +%s%N) ==="
                    cat "/proc/${CONTAINER_PID}/status"
                } >> "${OUT_DIR}/procstatus/snapshots.log" 2>/dev/null
            fi
            SNAP=$((SNAP+1))
            sleep 0.05
        done
    ) &
    POLL_PID=$!

    # ── 5. wait for service ──
    if ! timeout 30 bash -c \
        "until curl -s http://localhost:$PORT > /dev/null; do sleep 0.1; done"
    then
        echo "Container failed to start within timeout"
        kill "$POLL_PID" "$EVENTS_PID" 2>/dev/null
        docker rm -f "$CONTAINER_NAME" > /dev/null 2>&1
        continue
    fi

    end_time=$(date +%s%N)
    kill "$POLL_PID" "$EVENTS_PID" 2>/dev/null
    wait "$POLL_PID" "$EVENTS_PID" 2>/dev/null

    # ── 6. pull phase timestamps out of the container ──
    docker cp "${CONTAINER_NAME}:/tmp/phases.log" "${OUT_DIR}/phases.log" 2>/dev/null

    # ── 7. compute timings ──
    duration=$(( (end_time - start_time) / 1000000 ))

    # Parse phases.log for sub-phase times (all in ns, convert to ms)
    runtime_overhead_ms=0
    apache_init_ms=0
    if [ -f "${OUT_DIR}/phases.log" ]; then
        ENTRYPOINT_NS=$(grep PHASE_ENTRYPOINT "${OUT_DIR}/phases.log" | awk '{print $2}')
        PORT_READY_NS=$(grep PHASE_PORT_READY  "${OUT_DIR}/phases.log" | awk '{print $2}')

        if [ -n "$ENTRYPOINT_NS" ] && [ -n "$PORT_READY_NS" ]; then
            # Runtime overhead = wall-clock start → container entrypoint fires
            runtime_overhead_ms=$(( (ENTRYPOINT_NS - start_time) / 1000000 ))
            # Apache init = entrypoint fires → port 80 ready
            apache_init_ms=$(( (PORT_READY_NS - ENTRYPOINT_NS) / 1000000 ))
        fi
    fi

    # docker events: extract create and start timestamps
    sleep 0.2  # brief wait for event log to flush
    CREATE_TS=$(grep ' create$' "${OUT_DIR}/events.log" | head -1 | awk '{print $1}')
    START_TS=$(grep ' start$'  "${OUT_DIR}/events.log" | head -1 | awk '{print $1}')
    events_delta_ms=0
    if [ -n "$CREATE_TS" ] && [ -n "$START_TS" ]; then
        events_delta_ms=$(echo "($START_TS - $CREATE_TS) * 1000" | bc | cut -d. -f1)
    fi

    # ── 8. print summary ──
    echo "  Total wall-clock:    ${duration} ms"
    echo "  Runtime overhead:    ${runtime_overhead_ms} ms  (docker run → entrypoint)"
    echo "  Apache init:         ${apache_init_ms} ms        (entrypoint → port ready)"
    echo "  Events create→start: ${events_delta_ms} ms"
    echo "  Instrument dir:      ${OUT_DIR}/"

    total_time=$((total_time + duration))
    total_runtime_overhead=$((total_runtime_overhead + runtime_overhead_ms))
    total_apache_init=$((total_apache_init + apache_init_ms))

    docker rm -f "$CONTAINER_NAME" > /dev/null 2>&1
    sleep 1
    echo "-----------------------------------"
done

# ── 9. averages ──
average=$((total_time / ITERATIONS))
avg_overhead=$((total_runtime_overhead / ITERATIONS))
avg_apache=$((total_apache_init / ITERATIONS))

echo ""
echo "=== Averages over $ITERATIONS iteration(s) ==="
printf "%-28s %d ms\n" "Total startup:"         "$average"
printf "%-28s %d ms\n" "Runtime overhead:"      "$avg_overhead"
printf "%-28s %d ms\n" "Apache init:"           "$avg_apache"
printf "%-28s %d ms\n" "Unaccounted (overlap):" "$((average - avg_overhead - avg_apache))"
echo ""
echo "Full instrument data: ${INSTRUMENT_BASE}/${RUNTIME}/"