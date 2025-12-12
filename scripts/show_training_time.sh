#!/bin/bash

# Get parent directory of script directory (test_1234_567)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TIME_FILE="${SCRIPT_DIR}/training_times.txt"

if [ ! -f "${TIME_FILE}" ]; then
    echo "Error: Time record file not found ${TIME_FILE}"
    echo "Please run run_training.sh first to start training."
    exit 1
fi

echo "=========================================="
echo "Training Time Statistics Report"
echo "=========================================="
echo "Generated at: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# Read time file
source "${TIME_FILE}"

# Read configuration file (if exists)
CONFIG_FILE="${SCRIPT_DIR}/scripts/config.sh"
if [ -f "${CONFIG_FILE}" ]; then
    source "${CONFIG_FILE}"
else
    # If config file doesn't exist, try reading from TIME_FILE
    if [ -z "${NUM_CLIENTS}" ]; then
        NUM_CLIENTS=2
    fi
fi

# Display script running information
echo "=========================================="
echo "1. Management Script Running Information"
echo "=========================================="
echo "Number of clients: ${NUM_CLIENTS}"
echo "Launch time: ${LAUNCH_TIMESTAMP}"
echo "Script startup time: ${SCRIPT_LAUNCH_ELAPSED} seconds"
echo ""

# Display training time for each process
echo "=========================================="
echo "2. Process Training Time Statistics"
echo "=========================================="

# Server
if [ -n "${SERVER_TRAIN_ELAPSED}" ]; then
    echo "【Server】"
    echo "  Training start: ${SERVER_TRAIN_START_TIMESTAMP}"
    echo "  Training end: ${SERVER_TRAIN_END_TIMESTAMP}"
    echo "  Training duration: ${SERVER_TRAIN_ELAPSED} seconds"
    echo "        = ${SERVER_TRAIN_FORMATTED}"
    echo ""
else
    echo "【Server】"
    echo "  Status: Training in progress or incomplete"
    if [ -n "${SERVER_START_TIME}" ]; then
        CURRENT_TIME=$(date +%s)
        RUNNING_TIME=$((CURRENT_TIME - SERVER_START_TIME))
        DAYS=$((RUNNING_TIME / 86400))
        HOURS=$(((RUNNING_TIME % 86400) / 3600))
        MINUTES=$(((RUNNING_TIME % 3600) / 60))
        SECONDS=$((RUNNING_TIME % 60))
        if [ $DAYS -gt 0 ]; then
            echo "  Running for: ${DAYS}d ${HOURS}h ${MINUTES}m ${SECONDS}s"
        elif [ $HOURS -gt 0 ]; then
            echo "  Running for: ${HOURS}h ${MINUTES}m ${SECONDS}s"
        elif [ $MINUTES -gt 0 ]; then
            echo "  Running for: ${MINUTES}m ${SECONDS}s"
        else
            echo "  Running for: ${SECONDS}s"
        fi
    fi
    echo ""
fi

# All Clients
for ((i=1; i<=NUM_CLIENTS; i++)); do
    elapsed_var="CLIENT${i}_TRAIN_ELAPSED"
    elapsed=${!elapsed_var}
    
    start_timestamp_var="CLIENT${i}_TRAIN_START_TIMESTAMP"
    start_timestamp=${!start_timestamp_var}
    
    end_timestamp_var="CLIENT${i}_TRAIN_END_TIMESTAMP"
    end_timestamp=${!end_timestamp_var}
    
    formatted_var="CLIENT${i}_TRAIN_FORMATTED"
    formatted=${!formatted_var}
    
    start_time_var="CLIENT${i}_START_TIME"
    start_time=${!start_time_var}
    
    if [ -n "${elapsed}" ]; then
        echo "【Client${i}】"
        echo "  Training start: ${start_timestamp}"
        echo "  Training end: ${end_timestamp}"
        echo "  Training duration: ${elapsed} seconds"
        echo "        = ${formatted}"
        echo ""
    else
        echo "【Client${i}】"
        echo "  Status: Training in progress or incomplete"
        if [ -n "${start_time}" ]; then
            CURRENT_TIME=$(date +%s)
            RUNNING_TIME=$((CURRENT_TIME - start_time))
            DAYS=$((RUNNING_TIME / 86400))
            HOURS=$(((RUNNING_TIME % 86400) / 3600))
            MINUTES=$(((RUNNING_TIME % 3600) / 60))
            SECONDS=$((RUNNING_TIME % 60))
            if [ $DAYS -gt 0 ]; then
                echo "  Running for: ${DAYS}d ${HOURS}h ${MINUTES}m ${SECONDS}s"
            elif [ $HOURS -gt 0 ]; then
                echo "  Running for: ${HOURS}h ${MINUTES}m ${SECONDS}s"
            elif [ $MINUTES -gt 0 ]; then
                echo "  Running for: ${MINUTES}m ${SECONDS}s"
            else
                echo "  Running for: ${SECONDS}s"
            fi
        fi
        echo ""
    fi
done

# Calculate total training time (if all completed)
echo "=========================================="
echo "3. Overall Statistics"
echo "=========================================="

TOTAL_TRAIN_TIME=0
COMPLETED_COUNT=0

# Calculate Server
if [ -n "${SERVER_TRAIN_ELAPSED}" ]; then
    TOTAL_TRAIN_TIME=$((TOTAL_TRAIN_TIME + SERVER_TRAIN_ELAPSED))
    COMPLETED_COUNT=$((COMPLETED_COUNT + 1))
fi

# Calculate all Clients
for ((i=1; i<=NUM_CLIENTS; i++)); do
    elapsed_var="CLIENT${i}_TRAIN_ELAPSED"
    elapsed=${!elapsed_var}
    
    if [ -n "${elapsed}" ]; then
        TOTAL_TRAIN_TIME=$((TOTAL_TRAIN_TIME + elapsed))
        COMPLETED_COUNT=$((COMPLETED_COUNT + 1))
    fi
done

EXPECTED_TOTAL=$((NUM_CLIENTS + 1))
echo "Completed processes: ${COMPLETED_COUNT}/${EXPECTED_TOTAL}"

if [ $COMPLETED_COUNT -eq $EXPECTED_TOTAL ]; then
    DAYS=$((TOTAL_TRAIN_TIME / 86400))
    HOURS=$(((TOTAL_TRAIN_TIME % 86400) / 3600))
    MINUTES=$(((TOTAL_TRAIN_TIME % 3600) / 60))
    SECONDS=$((TOTAL_TRAIN_TIME % 60))
    
    echo "Total cumulative training time: ${TOTAL_TRAIN_TIME} seconds"
    if [ $DAYS -gt 0 ]; then
        echo "                              = ${DAYS}d ${HOURS}h ${MINUTES}m ${SECONDS}s"
    elif [ $HOURS -gt 0 ]; then
        echo "                              = ${HOURS}h ${MINUTES}m ${SECONDS}s"
    elif [ $MINUTES -gt 0 ]; then
        echo "                              = ${MINUTES}m ${SECONDS}s"
    fi
elif [ $COMPLETED_COUNT -gt 0 ]; then
    echo "Partial training completed cumulative time: ${TOTAL_TRAIN_TIME} seconds"
else
    echo "All training still in progress"
fi

echo ""
echo "=========================================="
echo "Detailed time file: ${TIME_FILE}"
echo "=========================================="
