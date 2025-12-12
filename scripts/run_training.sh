#!/bin/bash
set -e

# Get parent directory of script directory (test_1234_567)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Read configuration file
CONFIG_FILE="${SCRIPT_DIR}/scripts/config.sh"
if [ ! -f "${CONFIG_FILE}" ]; then
    echo "Error: Configuration file does not exist: ${CONFIG_FILE}"
    exit 1
fi
source "${CONFIG_FILE}"

echo "=========================================="
echo "Configuration Information"
echo "=========================================="
echo "Number of clients: ${NUM_CLIENTS}"
echo ""

# Verify all client directories exist
for ((i=1; i<=NUM_CLIENTS; i++)); do
    client_dir="${SCRIPT_DIR}/client${i}"
    if [ ! -d "${client_dir}" ]; then
        echo "Error: Client${i} directory does not exist: ${client_dir}"
        exit 1
    fi
    if [ ! -f "${client_dir}/scripts/train_client.sh" ]; then
        echo "Error: Client${i} training script does not exist: ${client_dir}/scripts/train_client.sh"
        exit 1
    fi
done

# Generate log file name (including date and time)
LOG_DATE=$(date +%Y%m%d_%H%M%S)

# Create log directories
mkdir -p "${SCRIPT_DIR}/server/my_log"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    mkdir -p "${SCRIPT_DIR}/client${i}/my_log"
done

# Define log file paths
SERVER_LOG="${SCRIPT_DIR}/server/my_log/train_${LOG_DATE}.txt"
declare -a CLIENT_LOGS
for ((i=1; i<=NUM_CLIENTS; i++)); do
    CLIENT_LOGS[$i]="${SCRIPT_DIR}/client${i}/my_log/train_${LOG_DATE}.txt"
done

# PID and timestamp file paths
PID_FILE="${SCRIPT_DIR}/training_pids.txt"
TIME_FILE="${SCRIPT_DIR}/training_times.txt"

# Create timer wrapper function
create_timer_wrapper() {
    local wrapper_file=$1
    local process_name=$2
    local target_script=$3
    local log_file=$4
    local time_file=$5
    
    cat > "${wrapper_file}" <<'WRAPPER_EOF'
#!/bin/bash
PROCESS_NAME="$1"
TARGET_SCRIPT="$2"
LOG_FILE="$3"
TIME_FILE="$4"

# Record training start time
TRAIN_START_TIME=$(date +%s)
TRAIN_START_TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

echo "=========================================" >> "${LOG_FILE}"
echo "${PROCESS_NAME} Training Started" >> "${LOG_FILE}"
echo "Start time: ${TRAIN_START_TIMESTAMP}" >> "${LOG_FILE}"
echo "=========================================" >> "${LOG_FILE}"

# Execute original training script
bash "${TARGET_SCRIPT}"
EXIT_CODE=$?

# Record training end time
TRAIN_END_TIME=$(date +%s)
TRAIN_END_TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
TRAIN_ELAPSED=$((TRAIN_END_TIME - TRAIN_START_TIME))

# Format duration
TRAIN_DAYS=$((TRAIN_ELAPSED / 86400))
TRAIN_HOURS=$(((TRAIN_ELAPSED % 86400) / 3600))
TRAIN_MINUTES=$(((TRAIN_ELAPSED % 3600) / 60))
TRAIN_SECONDS=$((TRAIN_ELAPSED % 60))

if [ $TRAIN_DAYS -gt 0 ]; then
    FORMATTED_TIME="${TRAIN_DAYS}d ${TRAIN_HOURS}h ${TRAIN_MINUTES}m ${TRAIN_SECONDS}s"
elif [ $TRAIN_HOURS -gt 0 ]; then
    FORMATTED_TIME="${TRAIN_HOURS}h ${TRAIN_MINUTES}m ${TRAIN_SECONDS}s"
elif [ $TRAIN_MINUTES -gt 0 ]; then
    FORMATTED_TIME="${TRAIN_MINUTES}m ${TRAIN_SECONDS}s"
else
    FORMATTED_TIME="${TRAIN_SECONDS}s"
fi

echo "" >> "${LOG_FILE}"
echo "=========================================" >> "${LOG_FILE}"
echo "${PROCESS_NAME} Training Completed" >> "${LOG_FILE}"
echo "=========================================" >> "${LOG_FILE}"
echo "Start time: ${TRAIN_START_TIMESTAMP}" >> "${LOG_FILE}"
echo "End time: ${TRAIN_END_TIMESTAMP}" >> "${LOG_FILE}"
echo "Training duration: ${TRAIN_ELAPSED} seconds (${FORMATTED_TIME})" >> "${LOG_FILE}"
echo "Exit code: ${EXIT_CODE}" >> "${LOG_FILE}"
echo "=========================================" >> "${LOG_FILE}"

# Append training time to time file (with lock to avoid conflicts)
(
    flock -x 200
    echo "" >> "${TIME_FILE}"
    echo "# ${PROCESS_NAME} Training Time Statistics" >> "${TIME_FILE}"
    echo "${PROCESS_NAME}_TRAIN_START=${TRAIN_START_TIME}" >> "${TIME_FILE}"
    echo "${PROCESS_NAME}_TRAIN_END=${TRAIN_END_TIME}" >> "${TIME_FILE}"
    echo "${PROCESS_NAME}_TRAIN_ELAPSED=${TRAIN_ELAPSED}" >> "${TIME_FILE}"
    echo "${PROCESS_NAME}_TRAIN_START_TIMESTAMP=\"${TRAIN_START_TIMESTAMP}\"" >> "${TIME_FILE}"
    echo "${PROCESS_NAME}_TRAIN_END_TIMESTAMP=\"${TRAIN_END_TIMESTAMP}\"" >> "${TIME_FILE}"
    echo "${PROCESS_NAME}_TRAIN_FORMATTED=\"${FORMATTED_TIME}\"" >> "${TIME_FILE}"
) 200>"${TIME_FILE}.lock"

exit ${EXIT_CODE}
WRAPPER_EOF
    
    chmod +x "${wrapper_file}"
}

echo "=========================================="
echo "Starting Training Processes"
echo "=========================================="
echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""
echo "Log files:"
echo "  Server:  ${SERVER_LOG}"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "  Client${i}: ${CLIENT_LOGS[$i]}"
done
echo ""

# Create temporary wrapper files
WRAPPER_DIR="${SCRIPT_DIR}/.tmp_wrappers"
mkdir -p "${WRAPPER_DIR}"

SERVER_WRAPPER="${WRAPPER_DIR}/server_wrapper_${LOG_DATE}.sh"
declare -a CLIENT_WRAPPERS
for ((i=1; i<=NUM_CLIENTS; i++)); do
    CLIENT_WRAPPERS[$i]="${WRAPPER_DIR}/client${i}_wrapper_${LOG_DATE}.sh"
done

# Generate wrappers
create_timer_wrapper "${SERVER_WRAPPER}" "SERVER" "${SCRIPT_DIR}/server/scripts/train_server.sh" "${SERVER_LOG}" "${TIME_FILE}"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    create_timer_wrapper "${CLIENT_WRAPPERS[$i]}" "CLIENT${i}" "${SCRIPT_DIR}/client${i}/scripts/train_client.sh" "${CLIENT_LOGS[$i]}" "${TIME_FILE}"
done

# Record total startup time
TOTAL_START_TIME=$(date +%s)
SCRIPT_START_TIME=$(date +%s)
SCRIPT_START_TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Start server (background execution with nohup)
echo "[$(date '+%H:%M:%S')] Starting Server..."
SERVER_START_TIME=$(date +%s)
cd "${SCRIPT_DIR}/server"
nohup bash "${SERVER_WRAPPER}" "SERVER" "scripts/train_server.sh" "${SERVER_LOG}" "${TIME_FILE}" >> "${SERVER_LOG}" 2>&1 &
SERVER_PID=$!
echo "  → Server PID: ${SERVER_PID} (running in background with timer)"

# Wait a few seconds for server to start first
echo "  → Waiting 10 seconds for Server initialization..."
sleep 10

# Start all clients (background execution with nohup)
declare -a CLIENT_PIDS
declare -a CLIENT_START_TIMES
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "[$(date '+%H:%M:%S')] Starting Client${i}..."
    CLIENT_START_TIMES[$i]=$(date +%s)
    cd "${SCRIPT_DIR}/client${i}"
    nohup bash "${CLIENT_WRAPPERS[$i]}" "CLIENT${i}" "scripts/train_client.sh" "${CLIENT_LOGS[$i]}" "${TIME_FILE}" >> "${CLIENT_LOGS[$i]}" 2>&1 &
    CLIENT_PIDS[$i]=$!
    echo "  → Client${i} PID: ${CLIENT_PIDS[$i]} (running in background with timer)"
done

TOTAL_END_TIME=$(date +%s)
TOTAL_ELAPSED=$((TOTAL_END_TIME - TOTAL_START_TIME))

# 保存 PID 到文件
{
    echo "SERVER_PID=${SERVER_PID}"
    for ((i=1; i<=NUM_CLIENTS; i++)); do
        echo "CLIENT${i}_PID=${CLIENT_PIDS[$i]}"
    done
} > "${PID_FILE}"

# Save time information to file
{
    echo "# ==========================================="
    echo "# Training Management Script Runtime Record"
    echo "# ==========================================="
    echo "# This file records startup information and training time for each process"
    echo ""
    echo "# Configuration information"
    echo "NUM_CLIENTS=${NUM_CLIENTS}"
    echo ""
    echo "# Script startup information"
    echo "LAUNCH_DATE=${LOG_DATE}"
    echo "LAUNCH_TIMESTAMP=\"${SCRIPT_START_TIMESTAMP}\""
    echo "SCRIPT_START_TIME=${SCRIPT_START_TIME}"
    echo "SCRIPT_LAUNCH_ELAPSED=${TOTAL_ELAPSED}"
    echo ""
    echo "# Start time for each process (for calculating runtime)"
    echo "SERVER_START_TIME=${SERVER_START_TIME}"
    for ((i=1; i<=NUM_CLIENTS; i++)); do
        echo "CLIENT${i}_START_TIME=${CLIENT_START_TIMES[$i]}"
    done
    echo ""
    echo "# Wrapper file paths"
    echo "SERVER_WRAPPER=\"${SERVER_WRAPPER}\""
    for ((i=1; i<=NUM_CLIENTS; i++)); do
        echo "CLIENT${i}_WRAPPER=\"${CLIENT_WRAPPERS[$i]}\""
    done
    echo ""
    echo "# Training time statistics (appended by wrapper after training completes)"
    echo "# Format:"
    echo "# SERVER_TRAIN_START=<timestamp>"
    echo "# SERVER_TRAIN_END=<timestamp>"
    echo "# SERVER_TRAIN_ELAPSED=<seconds>"
    echo "# SERVER_TRAIN_START_TIMESTAMP=\"YYYY-MM-DD HH:MM:SS\""
    echo "# SERVER_TRAIN_END_TIMESTAMP=\"YYYY-MM-DD HH:MM:SS\""
    echo "# SERVER_TRAIN_FORMATTED=\"Xh Ym Zs\""
} > "${TIME_FILE}"

echo ""
echo "=========================================="
echo "All Processes Started Successfully!"
echo "=========================================="
echo ""
echo "Process information:"
echo "  Server  - PID: ${SERVER_PID}"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "  Client${i} - PID: ${CLIENT_PIDS[$i]}"
done
echo ""
echo "Startup time: ${TOTAL_ELAPSED} seconds"
echo ""
echo "Information saved:"
echo "  PID file:  ${PID_FILE}"
echo "  Time file: ${TIME_FILE}"
echo ""
echo "=========================================="
echo "Follow-up Operation Commands"
echo "=========================================="
echo ""
echo "Check running status (including runtime):"
echo "  bash ${SCRIPT_DIR}/scripts/check_status.sh"
echo ""
echo "View training time statistics (including training duration):"
echo "  bash ${SCRIPT_DIR}/scripts/show_training_time.sh"
echo ""
echo "Verify process independence:"
echo "  bash ${SCRIPT_DIR}/scripts/verify_processes.sh"
echo ""
echo "Real-time log monitoring:"
echo "  tail -f ${SERVER_LOG}"
for ((i=1; i<=NUM_CLIENTS; i++)); do
    echo "  tail -f ${CLIENT_LOGS[$i]}"
done
echo ""
echo "Stop all training processes:"
echo "  bash ${SCRIPT_DIR}/scripts/stop_training.sh"
echo ""
echo "=========================================="
echo "Processes Running in Background (nohup)"
echo "You can safely close this terminal window"
echo "=========================================="
