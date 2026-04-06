#!/bin/bash

SERVER="172.17.0.1"
PORT=5201
DURATION=10

echo "=== TCP Streaming Throughput ==="
iperf3 -c $SERVER -p $PORT -t $DURATION

echo ""
echo "=== UDP Streaming Throughput ==="
iperf3 -c $SERVER -p $PORT -u -b 0 -t $DURATION

echo "done"