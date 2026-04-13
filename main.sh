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
  ["y"]="ycruncher"
  ["b"]="bonnie"
  ["s"]="stream"
  ["sy"]="sysbench"
  ["nc"]="net_curl"
  ["cb"]="container_bootup"
  ["ip"]="iperf"
)

# Defaults for suite mode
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
# CORE FUNCTIONS (from main.sh)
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

    # Special case: container_bootup
    if [ "$service" == "cb" ]; then
        log "INFO" "Running container bootup benchmark"
        ENGINE="$runtime" bash ./container_bootup/boot.sh "$numRuns"
        return
    fi
    # Build common args
    ARGS=( -d
    --memory="${MEMORY:-8g}"
    --memory-swap="${MEMORY:-8g}"
    --runtime="$runtime"
    --name "$image"
    )

    # Add cpuset only if NOT youki
    if [ "$runtime" != "youki" ]; then
    ARGS+=( --cpuset-cpus="${CPUSET:-0-3}" )
    fi

    if [ "$image" == "net_curl" ]; then
        ARGS+=( --add-host=host.docker.internal:host-gateway )
    fi

    # Debug print
    echo docker run "${ARGS[@]}" "$image" "$numRuns"

    # Run container
    docker run "${ARGS[@]}" "$image" "$numRuns"
    # echo "docker run -d --cpuset-cpus=${CPUSET:-0-3} --memory=${MEMORY:-8g} --memory-swap=${MEMORY:-8g} --runtime=$runtime --name $image $image $numRuns"
    # docker run -d --cpuset-cpus="${CPUSET:-0-3}" --memory="${MEMORY:-8g}" --memory-swap="${MEMORY:-8g}" --runtime="$runtime" --name "$image" "$image" "$numRuns"
    # # docker run -d --runtime="$runtime" --name "$image" "$image" "$numRuns"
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
# SUITE FUNCTIONS (from run.sh)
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

    # Build
    log_section "Building Benchmarks"
    if [ "$BENCHMARK" == "all" ]; then
        build_all
    else
        build_service "$BENCHMARK"
    fi

    # Run
    for runtime in "${RUNTIMES[@]}"; do
        # if ! command -v "$runtime" &>/dev/null && [ "$DRY_RUN" = false ]; then
        #     log "WARN" "Runtime $runtime not found, skipping"
        #     continue
        # fi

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
