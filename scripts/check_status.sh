#!/bin/bash

# Get parent directory of script directory (test_1234_567)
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

# Get GPU usage information for a process
get_gpu_usage() {
    local pid=$1
    if command -v nvidia-smi &> /dev/null; then
        local gpu_info=$(nvidia-smi --query-compute-apps=pid,gpu_uuid,used_memory --format=csv,noheader,nounits 2>/dev/null | grep "^$pid,")
        if [ -n "$gpu_info" ]; then
            local gpu_uuid=$(echo "$gpu_info" | cut -d',' -f2 | xargs)
            local gpu_mem=$(echo "$gpu_info" | cut -d',' -f3 | xargs)
            # Get GPU index number
            local gpu_idx=$(nvidia-smi --query-gpu=index,gpu_uuid --format=csv,noheader | grep "$gpu_uuid" | cut -d',' -f1 | xargs)
            # Get GPU name
            local gpu_name=$(nvidia-smi --query-gpu=gpu_uuid,name --format=csv,noheader | grep "$gpu_uuid" | cut -d',' -f2 | xargs)
            echo "GPU ${gpu_idx}: ${gpu_name}, VRAM: ${gpu_mem}MB"
        fi
    fi
}

if [ ! -f "${PID_FILE}" ]; then
    echo "No running training processes found."
    echo "PID file does not exist: ${PID_FILE}"
    exit 0
fi

echo "=========================================="
echo "Training Process Status Check"
echo "=========================================="
echo "Check time: $(date '+%Y-%m-%d %H:%M:%S')"
echo "Number of clients: ${NUM_CLIENTS}"
echo ""

source "${PID_FILE}"

# Read startup time
if [ -f "${TIME_FILE}" ]; then
    source "${TIME_FILE}"
fi

echo "Process running status:"
echo "------------------------------------------"

# Recursive function to find Python child process
find_python_child() {
    local parent_pid=$1
    # First find direct child processes
    local children=$(pgrep -P $parent_pid 2>/dev/null)
    for child in $children; do
        # Check if it's a python process
        if ps -p $child -o comm= 2>/dev/null | grep -q "python"; then
            echo $child
            return
        fi
        # Recursively find child's children
        local result=$(find_python_child $child)
        if [ -n "$result" ]; then
            echo $result
            return
        fi
    done
}

# Check Server
echo -n "Server (Bash PID ${SERVER_PID}): "
if ps -p ${SERVER_PID} > /dev/null 2>&1; then
    PYTHON_PID=$(find_python_child ${SERVER_PID})
    if [ -n "$PYTHON_PID" ]; then
        CPU=$(ps -o %cpu= -p ${PYTHON_PID} | tr -d ' ')
        MEM=$(ps -o %mem= -p ${PYTHON_PID} | tr -d ' ')
        echo "✓ Running"
        echo "  └─ Python PID: ${PYTHON_PID}"
        echo "     CPU: ${CPU}%, MEM: ${MEM}%"
        GPU_INFO=$(get_gpu_usage ${PYTHON_PID})
        if [ -n "$GPU_INFO" ]; then
            echo "     ${GPU_INFO}"
        fi
        if [ -n "${SERVER_START_TIME}" ]; then
            RUNTIME=$(calculate_runtime ${SERVER_START_TIME})
            echo "     Runtime: ${RUNTIME}"
        fi
    else
        echo "✓ Running (Python process not yet found)"
    fi
else
    echo "✗ Not running"
fi

echo ""

# Check all Clients
for ((i=1; i<=NUM_CLIENTS; i++)); do
    # Dynamically get PID variable name
    pid_var="CLIENT${i}_PID"
    pid=${!pid_var}
    
    # Dynamically get start time variable name
    start_time_var="CLIENT${i}_START_TIME"
    start_time=${!start_time_var}
    
    echo -n "Client${i} (Bash PID ${pid}): "
    if ps -p ${pid} > /dev/null 2>&1; then
        PYTHON_PID=$(find_python_child ${pid})
        if [ -n "$PYTHON_PID" ]; then
            CPU=$(ps -o %cpu= -p ${PYTHON_PID} | tr -d ' ')
            MEM=$(ps -o %mem= -p ${PYTHON_PID} | tr -d ' ')
            echo "✓ Running"
            echo "  └─ Python PID: ${PYTHON_PID}"
            echo "     CPU: ${CPU}%, MEM: ${MEM}%"
            GPU_INFO=$(get_gpu_usage ${PYTHON_PID})
            if [ -n "$GPU_INFO" ]; then
                echo "     ${GPU_INFO}"
            fi
            if [ -n "${start_time}" ]; then
                RUNTIME=$(calculate_runtime ${start_time})
                echo "     Runtime: ${RUNTIME}"
            fi
        else
            echo "✓ Running (Python process not yet found)"
        fi
    else
        echo "✗ Not running"
    fi
    
    echo ""
done

echo "=========================================="
echo "GPU Usage Overview"
echo "=========================================="
if command -v nvidia-smi &> /dev/null; then
    # Get GPUs used by current training processes
    TRAINING_GPUS=""
    if [ -n "$SERVER_PID" ]; then
        SERVER_PYTHON=$(find_python_child ${SERVER_PID} 2>/dev/null)
        if [ -n "$SERVER_PYTHON" ]; then
            TRAINING_GPUS="${TRAINING_GPUS} ${SERVER_PYTHON}"
        fi
    fi
    
    for ((i=1; i<=NUM_CLIENTS; i++)); do
        pid_var="CLIENT${i}_PID"
        pid=${!pid_var}
        if [ -n "$pid" ]; then
            CLIENT_PYTHON=$(find_python_child ${pid} 2>/dev/null)
            if [ -n "$CLIENT_PYTHON" ]; then
                TRAINING_GPUS="${TRAINING_GPUS} ${CLIENT_PYTHON}"
            fi
        fi
    done
    
    nvidia-smi --query-gpu=index,name,utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,power.limit --format=csv,noheader,nounits 2>/dev/null | while IFS=',' read -r idx name util mem_used mem_total temp power power_limit; do
        idx=$(echo $idx | xargs)
        name=$(echo $name | xargs)
        util=$(echo $util | xargs)
        mem_used=$(echo $mem_used | xargs)
        mem_total=$(echo $mem_total | xargs)
        temp=$(echo $temp | xargs)
        power=$(echo $power | xargs)
        power_limit=$(echo $power_limit | xargs)
        
        # Calculate VRAM usage percentage
        mem_percent=$(awk "BEGIN {printf \"%.1f\", ($mem_used/$mem_total)*100}")
        
        # Check if any training process is using this GPU
        gpu_uuid=$(nvidia-smi --query-gpu=index,gpu_uuid --format=csv,noheader | grep "^$idx," | cut -d',' -f2 | xargs)
        training_mark=""
        for pid in $TRAINING_GPUS; do
            if nvidia-smi --query-compute-apps=pid,gpu_uuid --format=csv,noheader 2>/dev/null | grep "^$pid," | grep -q "$gpu_uuid"; then
                training_mark=" [Training]"
                break
            fi
        done
        
        echo "GPU $idx: $name${training_mark}"
        echo "  Utilization: ${util}% (instantaneous), Temperature: ${temp}°C"
        echo "  VRAM: ${mem_used}MB / ${mem_total}MB (${mem_percent}%)"
        if [ -n "$power" ] && [ "$power" != "[N/A]" ]; then
            echo "  Power: ${power}W / ${power_limit}W"
        fi
        echo ""
    done
else
    echo "nvidia-smi not found, unable to query GPU information"
    echo ""
fi

echo "=========================================="
echo "Log File Locations"
echo "=========================================="
echo "  Server:  ${SCRIPT_DIR}/server/my_log/"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "  Client${i}: ${SCRIPT_DIR}/client${i}/my_log/"
done
echo ""
echo "View logs in real-time:"
echo "  tail -f ${SCRIPT_DIR}/server/my_log/train_*.txt"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "  tail -f ${SCRIPT_DIR}/client${i}/my_log/train_*.txt"
done
echo ""
