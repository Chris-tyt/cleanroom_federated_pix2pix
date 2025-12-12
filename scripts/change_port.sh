#!/bin/bash

# Get parent directory of script directory (test_1234_567)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Read configuration file
CONFIG_FILE="${SCRIPT_DIR}/scripts/config.sh"
if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: Configuration file does not exist: $CONFIG_FILE"
    exit 1
fi
source "$CONFIG_FILE"

# Default port
OLD_PORT=${1:-"5060"}
NEW_PORT=${2:-5061}

# If only one argument is provided, treat it as the new port and auto-detect old port
if [ $# -eq 1 ]; then
    NEW_PORT=$1
    # Auto-detect current port from server-A2.py
    SERVER_FILE="${SCRIPT_DIR}/server/server-A2.py"
    if [ -f "$SERVER_FILE" ]; then
        CURRENT_PORT=$(grep -oP 'server_address="0.0.0.0:\K[0-9]+' "$SERVER_FILE" | head -1)
        if [ -n "$CURRENT_PORT" ]; then
            OLD_PORT=$CURRENT_PORT
        fi
    fi
fi

if [ "$NEW_PORT" = "$OLD_PORT" ]; then
    echo "Error: New port cannot be the same as old port"
    exit 1
fi

echo "=========================================="
echo "Modify Flower Server/Client Port"
echo "=========================================="
echo "Number of clients: ${NUM_CLIENTS}"
echo "Old port: ${OLD_PORT}"
echo "New port: ${NEW_PORT}"
echo ""
echo "Usage:"
echo "  bash change_port.sh <new_port>           # Auto-detect current port"
echo "  bash change_port.sh <old_port> <new_port> # Manually specify old port"
echo ""

# Find all files to modify
FILES=("${SCRIPT_DIR}/server/server-A2.py")

# Dynamically add client files based on NUM_CLIENTS from config file
for i in $(seq 1 $NUM_CLIENTS); do
    FILES+=("${SCRIPT_DIR}/client${i}/client-A.py")
done

echo "Files to be modified:"
for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "  ✓ $file"
    else
        echo "  ✗ $file (does not exist)"
    fi
done

echo ""
read -p "Confirm port modification? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Operation cancelled"
    exit 0
fi

echo ""
echo "Modifying port..."
echo "----------------------------------------"

SUCCESS_COUNT=0
FAIL_COUNT=0

for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        # Backup original file
        cp "$file" "${file}.bak"
        
        # Replace port
        sed -i "s/server_address=\"0.0.0.0:${OLD_PORT}\"/server_address=\"0.0.0.0:${NEW_PORT}\"/g" "$file"
        
        # Check if modification succeeded
        if grep -q "0.0.0.0:${NEW_PORT}" "$file"; then
            echo "  ✓ $(basename $file) modified successfully"
            echo "    Backup: ${file}.bak"
            SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
        else
            echo "  ✗ $(basename $file) modification failed"
            # Restore backup
            mv "${file}.bak" "$file"
            FAIL_COUNT=$((FAIL_COUNT + 1))
        fi
    else
        echo "  ✗ $(basename $file) file does not exist"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done

echo ""
echo "=========================================="
echo "Modification Complete"
echo "=========================================="
echo "Success: ${SUCCESS_COUNT} files"
echo "Failed: ${FAIL_COUNT} files"
echo ""

if [ $SUCCESS_COUNT -gt 0 ]; then
    echo "New port: ${NEW_PORT}"
    echo ""
    echo "Next steps:"
    echo "1. Stop all old processes:"
    echo "   bash ${SCRIPT_DIR}/scripts/kill_all_training.sh"
    echo ""
    echo "2. Restart training:"
    echo "   bash ${SCRIPT_DIR}/scripts/run_training.sh"
    echo ""
    echo "To restore old configuration:"
    for file in "${FILES[@]}"; do
        if [ -f "${file}.bak" ]; then
            echo "  mv ${file}.bak $file"
        fi
    done
fi
