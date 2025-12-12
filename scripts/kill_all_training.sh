#!/bin/bash

# Emergency stop script - kill all related training processes
# Can be used even without PID file

echo "=========================================="
echo "Emergency Stop All Training Processes"
echo "=========================================="
echo "Warning: This script will stop all matching Python training processes"
echo "Including server-A2.py and client-A.py"
echo ""

# Find all related processes
echo "Finding running training processes..."
echo "----------------------------------------"

# Find server-A2.py
SERVER_PIDS=$(pgrep -f "server-A2.py" 2>/dev/null || true)
if [ -n "$SERVER_PIDS" ]; then
    echo "Server processes:"
    for pid in $SERVER_PIDS; do
        cmd=$(ps -p $pid -o args= 2>/dev/null || echo "unknown")
        echo "  PID $pid: $cmd"
    done
else
    echo "Server processes: None"
fi

# Find client-A.py
CLIENT_PIDS=$(pgrep -f "client-A.py" 2>/dev/null || true)
if [ -n "$CLIENT_PIDS" ]; then
    echo "Client processes:"
    for pid in $CLIENT_PIDS; do
        cmd=$(ps -p $pid -o args= 2>/dev/null || echo "unknown")
        echo "  PID $pid: $cmd"
    done
else
    echo "Client processes: None"
fi

# Find training script processes
SCRIPT_PIDS=$(pgrep -f "train_server.sh\|train_client.sh" 2>/dev/null || true)
if [ -n "$SCRIPT_PIDS" ]; then
    echo "Training script processes:"
    for pid in $SCRIPT_PIDS; do
        cmd=$(ps -p $pid -o args= 2>/dev/null || echo "unknown")
        echo "  PID $pid: $cmd"
    done
else
    echo "Training script processes: None"
fi

# Find wrapper processes
WRAPPER_PIDS=$(pgrep -f "wrapper.*\.sh" 2>/dev/null || true)
if [ -n "$WRAPPER_PIDS" ]; then
    echo "Wrapper processes:"
    for pid in $WRAPPER_PIDS; do
        cmd=$(ps -p $pid -o args= 2>/dev/null || echo "unknown")
        echo "  PID $pid: $cmd"
    done
else
    echo "Wrapper processes: None"
fi

ALL_PIDS="$SERVER_PIDS $CLIENT_PIDS $SCRIPT_PIDS $WRAPPER_PIDS"
ALL_PIDS=$(echo $ALL_PIDS | tr ' ' '\n' | sort -u | tr '\n' ' ')

if [ -z "$ALL_PIDS" ] || [ "$ALL_PIDS" = " " ]; then
    echo ""
    echo "No processes found that need stopping"
    exit 0
fi

echo ""
read -p "Confirm stopping all above processes? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Operation cancelled"
    exit 0
fi

echo ""
echo "Stopping all processes..."
echo "----------------------------------------"

# Step 1: Gentle termination
echo "Step 1: Sending TERM signal..."
for pid in $ALL_PIDS; do
    if ps -p $pid > /dev/null 2>&1; then
        echo -n "  Terminating PID $pid... "
        kill $pid 2>/dev/null && echo "✓" || echo "✗"
    fi
done

echo ""
echo "Waiting for processes to terminate..."
sleep 3

# Step 2: Force terminate remaining processes
echo ""
echo "Step 2: Checking and forcing termination of remaining processes..."
KILLED_COUNT=0
for pid in $ALL_PIDS; do
    if ps -p $pid > /dev/null 2>&1; then
        echo -n "  Forcing termination of PID $pid... "
        kill -9 $pid 2>/dev/null && echo "✓" || echo "✗"
        KILLED_COUNT=$((KILLED_COUNT + 1))
    fi
done

if [ $KILLED_COUNT -eq 0 ]; then
    echo "  All processes terminated"
fi

# Check again
echo ""
echo "Final check..."
REMAINING_SERVER=$(pgrep -f "server-A2.py" 2>/dev/null || true)
REMAINING_CLIENT=$(pgrep -f "client-A.py" 2>/dev/null || true)

if [ -z "$REMAINING_SERVER" ] && [ -z "$REMAINING_CLIENT" ]; then
    echo "✓ All training processes successfully stopped"
else
    echo "⚠ Warning: Some processes still running"
    if [ -n "$REMAINING_SERVER" ]; then
        echo "  Server PIDs: $REMAINING_SERVER"
    fi
    if [ -n "$REMAINING_CLIENT" ]; then
        echo "  Client PIDs: $REMAINING_CLIENT"
    fi
fi

echo ""
echo "=========================================="
echo "Operation Complete"
echo "=========================================="
