#!/bin/bash

# Script to clean all training logs and temporary files

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_NAME=$(basename "$SCRIPT_DIR")

# Read configuration file
CONFIG_FILE="${SCRIPT_DIR}/scripts/config.sh"
if [ -f "${CONFIG_FILE}" ]; then
    source "${CONFIG_FILE}"
else
    # If config file doesn't exist, use default value
    NUM_CLIENTS=2
fi

echo "=========================================="
echo "Clean Training Logs and Temporary Files"
echo "=========================================="
echo "Project: $PROJECT_NAME"
echo "Path: $SCRIPT_DIR"
echo "Number of clients: ${NUM_CLIENTS}"
echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# Check if training is running
PID_FILE="${SCRIPT_DIR}/training_pids.txt"
if [ -f "${PID_FILE}" ]; then
    echo "⚠️  Detected PID file exists, checking training processes..."
    source "${PID_FILE}"
    
    running=0
    
    # Check Server
    if ps -p ${SERVER_PID} > /dev/null 2>&1; then
        echo "  ✗ Server (PID ${SERVER_PID}) is running"
        running=1
    fi
    
    # Check all Clients
    for ((i=1; i<=NUM_CLIENTS; i++)); do
        pid_var="CLIENT${i}_PID"
        pid=${!pid_var}
        
        if ps -p ${pid} > /dev/null 2>&1; then
            echo "  ✗ Client${i} (PID ${pid}) is running"
            running=1
        fi
    done
    
    if [ $running -eq 1 ]; then
        echo ""
        echo "❌ Error: Training processes are running!"
        echo "   Please stop training before cleaning logs"
        echo ""
        echo "Stop training: bash ${SCRIPT_DIR}/scripts/stop_training.sh"
        exit 1
    fi
    
    echo "  ✓ No training processes running"
    echo ""
fi

# Count files to delete
echo "Counting logs and temporary files..."
echo "----------------------------------------"

log_count=0
wrapper_count=0
total_size=0

# Count server/my_log directory
log_dir="${SCRIPT_DIR}/server/my_log"
if [ -d "$log_dir" ]; then
    count=$(find "$log_dir" -type f -name "*.txt" 2>/dev/null | wc -l)
    size=$(du -sb "$log_dir" 2>/dev/null | awk '{print $1}')
    log_count=$((log_count + count))
    total_size=$((total_size + size))
    if [ $count -gt 0 ]; then
        echo "  server/my_log/: $count files"
    fi
fi

# Count my_log directories for all clients
for ((i=1; i<=NUM_CLIENTS; i++)); do
    log_dir="${SCRIPT_DIR}/client${i}/my_log"
    if [ -d "$log_dir" ]; then
        count=$(find "$log_dir" -type f -name "*.txt" 2>/dev/null | wc -l)
        size=$(du -sb "$log_dir" 2>/dev/null | awk '{print $1}')
        log_count=$((log_count + count))
        total_size=$((total_size + size))
        if [ $count -gt 0 ]; then
            echo "  client${i}/my_log/: $count files"
        fi
    fi
done

# Count temporary wrappers
wrapper_dir="${SCRIPT_DIR}/.tmp_wrappers"
if [ -d "$wrapper_dir" ]; then
    wrapper_count=$(find "$wrapper_dir" -type f -name "*.sh" 2>/dev/null | wc -l)
    size=$(du -sb "$wrapper_dir" 2>/dev/null | awk '{print $1}')
    total_size=$((total_size + size))
    if [ $wrapper_count -gt 0 ]; then
        echo "  .tmp_wrappers/: $wrapper_count files"
    fi
fi

# Format total size
if [ $total_size -gt 1073741824 ]; then
    size_str=$(awk "BEGIN {printf \"%.2f GB\", $total_size/1073741824}")
elif [ $total_size -gt 1048576 ]; then
    size_str=$(awk "BEGIN {printf \"%.2f MB\", $total_size/1048576}")
elif [ $total_size -gt 1024 ]; then
    size_str=$(awk "BEGIN {printf \"%.2f KB\", $total_size/1024}")
else
    size_str="${total_size} bytes"
fi

echo ""
echo "Total:"
echo "  Log files: $log_count"
echo "  Wrapper scripts: $wrapper_count"
echo "  Total size: $size_str"
echo ""

if [ $log_count -eq 0 ] && [ $wrapper_count -eq 0 ]; then
    echo "✓ No files need cleaning"
    exit 0
fi

# Confirm deletion
read -p "Confirm deleting these files? (y/N) " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled"
    exit 0
fi

echo ""
echo "=========================================="
echo "Starting Cleanup"
echo "=========================================="
echo ""

deleted_count=0

# Clean server/my_log
echo "Cleaning server/my_log/..."
if [ -d "${SCRIPT_DIR}/server/my_log" ]; then
    count=$(find "${SCRIPT_DIR}/server/my_log" -type f -name "*.txt" 2>/dev/null | wc -l)
    find "${SCRIPT_DIR}/server/my_log" -type f -name "*.txt" -delete 2>/dev/null
    echo "  ✓ Deleted $count files"
    deleted_count=$((deleted_count + count))
fi

# Clean all client my_log directories
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "Cleaning client${i}/my_log/..."
    if [ -d "${SCRIPT_DIR}/client${i}/my_log" ]; then
        count=$(find "${SCRIPT_DIR}/client${i}/my_log" -type f -name "*.txt" 2>/dev/null | wc -l)
        find "${SCRIPT_DIR}/client${i}/my_log" -type f -name "*.txt" -delete 2>/dev/null
        echo "  ✓ Deleted $count files"
        deleted_count=$((deleted_count + count))
    fi
done

# Clean .tmp_wrappers
echo "Cleaning .tmp_wrappers/..."
if [ -d "${SCRIPT_DIR}/.tmp_wrappers" ]; then
    count=$(find "${SCRIPT_DIR}/.tmp_wrappers" -type f -name "*.sh" 2>/dev/null | wc -l)
    find "${SCRIPT_DIR}/.tmp_wrappers" -type f -name "*.sh" -delete 2>/dev/null
    echo "  ✓ Deleted $count files"
    deleted_count=$((deleted_count + count))
fi

# Clean lock files
echo "Cleaning lock files..."
if [ -f "${SCRIPT_DIR}/training_times.txt.lock" ]; then
    rm -f "${SCRIPT_DIR}/training_times.txt.lock"
    echo "  ✓ Deleted training_times.txt.lock"
fi

# Ask if training_times.txt and training_pids.txt should also be deleted
echo ""
if [ -f "${SCRIPT_DIR}/training_times.txt" ] || [ -f "${SCRIPT_DIR}/training_pids.txt" ]; then
    echo "The following files contain training information:"
    [ -f "${SCRIPT_DIR}/training_times.txt" ] && echo "  - training_times.txt (training time records)"
    [ -f "${SCRIPT_DIR}/training_pids.txt" ] && echo "  - training_pids.txt (process IDs)"
    echo ""
    read -p "Delete these files as well? (y/N) " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        [ -f "${SCRIPT_DIR}/training_times.txt" ] && rm -f "${SCRIPT_DIR}/training_times.txt" && echo "  ✓ Deleted training_times.txt"
        [ -f "${SCRIPT_DIR}/training_pids.txt" ] && rm -f "${SCRIPT_DIR}/training_pids.txt" && echo "  ✓ Deleted training_pids.txt"
    else
        echo "  Keeping training record files"
    fi
fi

echo ""
echo "=========================================="
echo "✓ Cleanup Complete"
echo "=========================================="
echo "Deleted $deleted_count files in total"
echo ""
