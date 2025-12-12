#!/bin/bash

# Get parent directory of script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PID_FILE="${SCRIPT_DIR}/training_pids.txt"
TIME_FILE="${SCRIPT_DIR}/training_times.txt"

# Read configuration file
CONFIG_FILE="${SCRIPT_DIR}/scripts/config.sh"
if [ -f "${CONFIG_FILE}" ]; then
    source "${CONFIG_FILE}"
else
    # If config file doesn't exist, try reading from TIME_FILE
    if [ -f "${TIME_FILE}" ]; then
        source "${TIME_FILE}"
    fi
    # If still no NUM_CLIENTS, use default value
    if [ -z "${NUM_CLIENTS}" ]; then
        NUM_CLIENTS=2
    fi
fi

# Function to calculate runtime duration
calculate_runtime() {
    local start_time=$1
    local current_time=$(date +%s)
    local elapsed=$((current_time - start_time))
    
    local days=$((elapsed / 86400))
    local hours=$(((elapsed % 86400) / 3600))
    local minutes=$(((elapsed % 3600) / 60))
    local seconds=$((elapsed % 60))
    
    if [ $days -gt 0 ]; then
        echo "${days}d ${hours}h ${minutes}m ${seconds}s"
    elif [ $hours -gt 0 ]; then
        echo "${hours}h ${minutes}m ${seconds}s"
    elif [ $minutes -gt 0 ]; then
        echo "${minutes}m ${seconds}s"
    else
        echo "${seconds}s"
    fi
}

# Recursively collect all PIDs in process tree
collect_process_tree() {
    local pid=$1
    local pids=()
    
    # Add current process
    if ps -p $pid > /dev/null 2>&1; then
        pids+=($pid)
        
        # Recursively find all child processes
        local children=$(pgrep -P $pid 2>/dev/null || true)
        for child in $children; do
            local child_pids=$(collect_process_tree $child)
            pids+=($child_pids)
        done
    fi
    
    echo "${pids[@]}"
}

# Recursively kill process tree
kill_process_tree() {
    local pid=$1
    local signal=${2:-TERM}
    
    # First recursively kill all child processes (starting from leaf nodes)
    local children=$(pgrep -P $pid 2>/dev/null || true)
    for child in $children; do
        kill_process_tree $child $signal
    done
    
    # Finally kill parent process
    if ps -p $pid > /dev/null 2>&1; then
        kill -$signal $pid 2>/dev/null || true
    fi
}

if [ ! -f "${PID_FILE}" ]; then
    echo "=========================================="
    echo "Error: PID file not found"
    echo "=========================================="
    echo "PID file path: ${PID_FILE}"
    echo ""
    echo "Possible reasons:"
    echo "  1. Training processes not yet started"
    echo "  2. Training processes already stopped"
    echo "  3. PID file accidentally deleted"
    echo ""
    echo "If training processes are running, you can manually find them:"
    echo "  ps -ef | grep -E 'train_server.sh|train_client.sh|server-A|client-A'"
    exit 1
fi

echo "=========================================="
echo "Stopping Training Processes"
echo "=========================================="
echo "Stop time: $(date '+%Y-%m-%d %H:%M:%S')"
echo "Number of clients: ${NUM_CLIENTS}"
echo ""

# Read PID file
source "${PID_FILE}"

# Read startup time and display runtime
if [ -f "${TIME_FILE}" ]; then
    source "${TIME_FILE}"
    echo "Training information:"
    echo "  Launch time: ${LAUNCH_TIMESTAMP}"
    echo ""
fi

echo "Main process PIDs:"
echo "  Server:  ${SERVER_PID}"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    pid_var="CLIENT${i}_PID"
    echo "  Client${i}: ${!pid_var}"
done
echo ""

# Display runtime
if [ -f "${TIME_FILE}" ]; then
    echo "Runtime:"
    if [ -n "${SERVER_START_TIME}" ]; then
        RUNTIME=$(calculate_runtime ${SERVER_START_TIME})
        echo "  Server:  ${RUNTIME}"
    fi
    for ((i=1; i<=NUM_CLIENTS; i++)); do
        start_time_var="CLIENT${i}_START_TIME"
        start_time=${!start_time_var}
        if [ -n "${start_time}" ]; then
            RUNTIME=$(calculate_runtime ${start_time})
            echo "  Client${i}: ${RUNTIME}"
        fi
    done
    echo ""
fi

echo "Collecting process tree information..."
echo "----------------------------------------"

# Collect all processes to stop
ALL_PIDS=()

# Handle Server
if ps -p ${SERVER_PID} > /dev/null 2>&1; then
    echo "Server (PID ${SERVER_PID}): ✓ Running"
    
    # Collect complete process tree
    tree_pids=$(collect_process_tree ${SERVER_PID})
    
    # Display process tree
    for tpid in $tree_pids; do
        if [ "$tpid" != "${SERVER_PID}" ]; then
            cmd=$(ps -p $tpid -o comm= 2>/dev/null || echo "unknown")
            args=$(ps -p $tpid -o args= 2>/dev/null | head -c 60)
            echo "  └─ PID $tpid ($cmd): $args"
        fi
    done
    
    ALL_PIDS+=($tree_pids)
else
    echo "Server (PID ${SERVER_PID}): ✗ Not running"
fi

# Handle all Clients
for ((i=1; i<=NUM_CLIENTS; i++)); do
    pid_var="CLIENT${i}_PID"
    pid=${!pid_var}
    
    if ps -p ${pid} > /dev/null 2>&1; then
        echo "Client${i} (PID ${pid}): ✓ Running"
        
        # Collect complete process tree
        tree_pids=$(collect_process_tree ${pid})
        
        # Display process tree
        for tpid in $tree_pids; do
            if [ "$tpid" != "${pid}" ]; then
                cmd=$(ps -p $tpid -o comm= 2>/dev/null || echo "unknown")
                args=$(ps -p $tpid -o args= 2>/dev/null | head -c 60)
                echo "  └─ PID $tpid ($cmd): $args"
            fi
        done
        
        ALL_PIDS+=($tree_pids)
    else
        echo "Client${i} (PID ${pid}): ✗ Not running"
    fi
done

echo ""

if [ ${#ALL_PIDS[@]} -eq 0 ]; then
    echo "=========================================="
    echo "No processes need to be stopped"
    echo "=========================================="
    rm -f "${PID_FILE}"
    exit 0
fi

echo "Total ${#ALL_PIDS[@]} processes to stop"
echo ""

# Step 1: Gentle termination (TERM signal)
echo "=========================================="
echo "Step 1: Gentle Termination (SIGTERM)"
echo "=========================================="
echo ""

# Terminate Server
if ps -p ${SERVER_PID} > /dev/null 2>&1; then
    echo "Terminating Server process tree (PID ${SERVER_PID})..."
    kill_process_tree ${SERVER_PID} TERM
fi

# Terminate all Clients
for ((i=1; i<=NUM_CLIENTS; i++)); do
    pid_var="CLIENT${i}_PID"
    pid=${!pid_var}
    
    if ps -p ${pid} > /dev/null 2>&1; then
        echo "Terminating Client${i} process tree (PID ${pid})..."
        kill_process_tree ${pid} TERM
    fi
done

echo ""
echo "Waiting for processes to terminate (5 seconds)..."
sleep 5

# Step 2: Check and force terminate remaining processes
echo ""
echo "=========================================="
echo "Step 2: Check Remaining Processes"
echo "=========================================="
echo ""

REMAINING_PIDS=()
for pid in "${ALL_PIDS[@]}"; do
    if ps -p $pid > /dev/null 2>&1; then
        REMAINING_PIDS+=($pid)
    fi
done

if [ ${#REMAINING_PIDS[@]} -eq 0 ]; then
    echo "✓ All processes successfully terminated"
else
    echo "Found ${#REMAINING_PIDS[@]} remaining processes, forcing termination..."
    echo ""
    
    for pid in "${REMAINING_PIDS[@]}"; do
        if ps -p $pid > /dev/null 2>&1; then
            cmd=$(ps -p $pid -o comm= 2>/dev/null || echo "unknown")
            echo -n "  Forcing termination of PID $pid ($cmd)... "
            kill -9 $pid 2>/dev/null || true
            echo "✓"
        fi
    done
    
    sleep 1
    
    # Final verification
    echo ""
    still_alive=0
    for pid in "${REMAINING_PIDS[@]}"; do
        if ps -p $pid > /dev/null 2>&1; then
            echo "  ⚠ PID $pid still running (may need manual handling)"
            still_alive=$((still_alive + 1))
        fi
    done
    
    if [ $still_alive -eq 0 ]; then
        echo "  ✓ All remaining processes forcefully terminated"
    fi
fi

# Step 3: Extra safeguard - check project-related training processes
echo ""
echo "=========================================="
echo "Step 3: Final Check"
echo "=========================================="
echo ""

project_name=$(basename "$SCRIPT_DIR")
orphan_procs=$(ps -ef | grep -E "train_server.sh|train_client.sh|server-A|client-A" | grep "$project_name" | grep -v grep | awk '{print $2}' || true)

if [ -n "$orphan_procs" ]; then
    echo "⚠ Found project-related orphan processes, cleaning up..."
    for pid in $orphan_procs; do
        # Check if PID is already in handled list
        already_handled=0
        for handled_pid in "${ALL_PIDS[@]}"; do
            if [ "$pid" == "$handled_pid" ]; then
                already_handled=1
                break
            fi
        done
        
        if [ $already_handled -eq 0 ] && ps -p $pid > /dev/null 2>&1; then
            cmd=$(ps -p $pid -o args= 2>/dev/null | head -c 80)
            echo "  Cleaning up PID $pid: $cmd"
            kill -9 $pid 2>/dev/null || true
        fi
    done
else
    echo "✓ No orphan processes found"
fi

echo ""
echo "=========================================="
echo "Cleanup"
echo "=========================================="
echo ""

echo "Deleting PID file: ${PID_FILE}"
rm -f "${PID_FILE}"

if [ -f "${TIME_FILE}" ]; then
    echo "Keeping time record: ${TIME_FILE}"
    echo "  (Can be used to view training duration statistics)"
fi

echo ""
echo "=========================================="
echo "✓ All Training Processes Successfully Stopped"
echo "=========================================="
echo ""
