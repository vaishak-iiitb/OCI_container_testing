#!/bin/bash

PHASES=/tmp/phases.log

# Phase 1: entrypoint is alive
echo "PHASE_ENTRYPOINT $(date +%s%N)" > "$PHASES"

# Phase 2: network interface up (relevant for kata — virtio-net init delay)
ip addr show eth0 >> "$PHASES" 2>&1
echo "PHASE_NETUP $(date +%s%N)" >> "$PHASES"

# Start Apache in background
httpd-foreground &
HTTPD_PID=$!

# Phase 3: port 80 bound
until ss -tlnp 2>/dev/null | grep -q ':80'; do
    sleep 0.01
done
echo "PHASE_PORT_READY $(date +%s%N)" >> "$PHASES"

# Flush to disk — critical for gVisor (gofer needs time to sync)
sync
sleep 2

# Hand off — wait keeps the container alive
wait "$HTTPD_PID"