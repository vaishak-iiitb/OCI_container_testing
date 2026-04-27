#!/bin/bash

set -e

################################################################################
# CONFIGURATION
################################################################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/benchmark_logs"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="${LOG_DIR}/benchmark_results_${TIMESTAMP}.txt"
CPUSET="0-7"
MEMORY="8g"
MEMORY_SWAP="8g"
ENGINE="${ENGINE:-runc}"

declare -A IMAGES=(
  ["y"]="ycruncher_low"
  ["b"]="bonnie_low"
  ["s"]="stream_low"
  ["sy"]="sysbench_low"
  ["nc"]="net_curl_low"
  ["cb"]="container_bootup_low"
)

NUM_ITERATIONS=5
BENCHMARK="all"
RUNTIMES=("runc" "crun" "youki" "runsc" "io.containerd.kata.v2")
DRY_RUN=false

################################################################################
# LOGGING
################################################################################

log() {
    local level=$1
    shift
    local msg="$@"
    local ts=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[${ts}] [${level}] ${msg}" | tee -a "${RESULTS_FILE}"
}

log_section() {
    echo "" | tee -a "${RESULTS_FILE}"
    echo "==================================================================" | tee -a "${RESULTS_FILE}"
    echo "$@" | tee -a "${RESULTS_FILE}"
    echo "==================================================================" | tee -a "${RESULTS_FILE}"
}

exec > >(tee -a "$RESULTS_FILE cmd") 2>&1

################################################################################
# CORE FUNCTIONS
################################################################################

build_service() {
    local service=$1
    local image=${IMAGES[$service]}

    if [ -z "$image" ]; then
        echo "Unknown service: $service"
        exit 1
    fi

    log "INFO" "Building $service"
    [ "$DRY_RUN" = true ] && return

    docker build -t "$image" "./$image"

    # Ensure entrypoint is executable inside the image (cb only)
    # The Dockerfile already does this via RUN chmod, but guard here too.
}

run_service() {
    local service=$1
    local numRuns=${2:-1}
    local runtime=${3:-$ENGINE}
    local image=${IMAGES[$service]}

    if [ -z "$image" ]; then
        echo "Unknown service: $service"
        exit 1
    fi

    log "INFO" "Running $service (runtime=$runtime)"

    if [ "$DRY_RUN" = true ]; then
        log "INFO" "[DRY-RUN] docker run $image"
        return
    fi

    if [ "$service" == "cb" ]; then
        log "INFO" "Running container bootup benchmark"
        ENGINE="$runtime" bash ./container_bootup_low/boot.sh "$numRuns"
        return
    fi

    # Build common args (no --name here, handled per-service below)
    ARGS=(
        -d
        --memory="${MEMORY:-8g}"
        --memory-swap="${MEMORY:-8g}"
        --runtime="$runtime"
    )

    if [ "$runtime" != "youki" ]; then
        ARGS+=( --cpuset-cpus="${CPUSET:-0-7}" )
    fi

    if [ "$service" == "b" ]; then
        CONTAINER_NAME="bonnie-${runtime}-$(date +%s)"
        OUT_DIR="./bonnie_instrument/${runtime}/run_${numRuns}"
        mkdir -p "$OUT_DIR"

        # host-side iostat during the run
        CONTAINER_DEVICE=$(df /var/lib/docker | tail -1 | awk '{print $1}' | sed 's|/dev/||')
        iostat -x "$CONTAINER_DEVICE" 1 > "${OUT_DIR}/iostat.txt" &
        IOSTAT_PID=$!

        docker run "${ARGS[@]}" --name "$CONTAINER_NAME" "$image" "$numRuns"

        kill $IOSTAT_PID 2>/dev/null

        docker logs "$CONTAINER_NAME"

        # pull instrumentation before rm
        docker cp "${CONTAINER_NAME}:/results/." "${OUT_DIR}/" 2>/dev/null \
            && log "INFO" "Bonnie instrument data: ${OUT_DIR}/" \
            || log "WARN" "docker cp failed — /results may be empty"

        docker rm "$CONTAINER_NAME"
        return
    fi

    # default path for all other benchmarks
    ARGS+=( --name "$image" )
    echo docker run "${ARGS[@]}" "$image" "$numRuns"
    docker run "${ARGS[@]}" "$image" "$numRuns"
    docker logs -f "$image"
    docker rm "$image"
}

build_all() {
    for s in "${!IMAGES[@]}"; do
        build_service "$s"
    done
}

run_all() {
    for s in "${!IMAGES[@]}"; do
        run_service "$s"
    done
}

################################################################################
# SUITE FUNCTIONS
################################################################################

run_benchmark_iteration() {
    local runtime=$1
    local benchmark=$2
    local iteration=$3

    log "INFO" "[Runtime=$runtime] [Benchmark=$benchmark] [Iteration=$iteration/$NUM_ITERATIONS]"

    if ! run_service "$benchmark" 1 "$runtime"; then
        log "WARN" "Failed iteration"
        return 1
    fi
}

run_suite() {
    mkdir -p "$LOG_DIR"

    log_section "Benchmark Suite Started"
    log "INFO" "Benchmark: $BENCHMARK"
    log "INFO" "Iterations: $NUM_ITERATIONS"
    log "INFO" "Runtimes: ${RUNTIMES[*]}"

    log_section "Building Benchmarks"
    if [ "$BENCHMARK" == "all" ]; then
        build_all
    else
        build_service "$BENCHMARK"
    fi

    for runtime in "${RUNTIMES[@]}"; do
        log_section "Runtime: $runtime"

        for ((i=1; i<=NUM_ITERATIONS; i++)); do
            if [ "$BENCHMARK" == "all" ]; then
                for s in "${!IMAGES[@]}"; do
                    run_benchmark_iteration "$runtime" "$s" "$i"
                done
            else
                run_benchmark_iteration "$runtime" "$BENCHMARK" "$i"
            fi

            if [ $i -lt $NUM_ITERATIONS ] && [ "$DRY_RUN" = false ]; then
                log "INFO" "Cooling down (10s)"
                sleep 10
            fi
        done
    done

    log_section "Cleanup"
    if [ "$DRY_RUN" = false ]; then
        docker rm -f $(docker ps -aq) 2>/dev/null || true
    fi

    log_section "Suite Completed"
}

################################################################################
# CLI HANDLER
################################################################################

usage() {
cat <<EOF
Usage:
  ./main.sh build <service|all>
  ./main.sh run <service|all>
  ./main.sh suite [options]

Suite options:
  -b <benchmark>      (default: all)
  -i <iterations>     (default: 5)
  -r <r1,r2,...>      runtimes
  -d                  dry-run
EOF
}

MODE=$1
shift

case "$MODE" in
    build)
        TARGET=$1
        [ "$TARGET" == "all" ] && build_all || build_service "$TARGET"
        ;;
    run)
        TARGET=$1
        shift
        [ "$TARGET" == "all" ] && run_all || run_service "$TARGET" "$@"
        ;;
    suite)
        while [[ $# -gt 0 ]]; do
            case $1 in
                -b) BENCHMARK="$2"; shift 2 ;;
                -i) NUM_ITERATIONS="$2"; shift 2 ;;
                -r) IFS=',' read -ra RUNTIMES <<< "$2"; shift 2 ;;
                -d) DRY_RUN=true; shift ;;
                *) usage; exit 1 ;;
            esac
        done
        run_suite
        ;;
    *)
        usage
        exit 1
        ;;
esac