#!/bin/bash

# Kill processes occupying specified port

PORT=${1:-5060}

if [ -z "$PORT" ]; then
    echo "Usage: $0 <port_number>"
    echo "Example: $0 5060"
    exit 1
fi

# Validate port number
if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
    echo "Error: Invalid port number '$PORT'"
    echo "Port number must be between 1-65535"
    exit 1
fi

echo "=========================================="
echo "Finding Processes Using Port ${PORT}"
echo "=========================================="
echo ""

# Try using lsof to find processes
PIDS=""
if command -v lsof &> /dev/null; then
    echo "Using lsof to find processes..."
    PIDS=$(lsof -ti :${PORT} 2>/dev/null)
fi

# If lsof is not available or found nothing, try using ss
if [ -z "$PIDS" ] && command -v ss &> /dev/null; then
    echo "Using ss to find processes..."
    PIDS=$(ss -lptn "sport = :${PORT}" 2>/dev/null | grep -oP 'pid=\K[0-9]+' | sort -u)
fi

# If still not found, try using netstat
if [ -z "$PIDS" ] && command -v netstat &> /dev/null; then
    echo "Using netstat to find processes..."
    PIDS=$(netstat -tlnp 2>/dev/null | grep ":${PORT} " | grep -oP '[0-9]+/.*' | cut -d'/' -f1 | sort -u)
fi

# If still not found, try using fuser
if [ -z "$PIDS" ] && command -v fuser &> /dev/null; then
    echo "Using fuser to find processes..."
    PIDS=$(fuser ${PORT}/tcp 2>/dev/null | tr -s ' ' '\n' | grep -v '^$')
fi

if [ -z "$PIDS" ]; then
    echo "✓ Port ${PORT} is not occupied"
    echo ""
    echo "Hint: If the port is actually occupied but not found, root permissions may be required"
    echo "Try: sudo $0 ${PORT}"
    exit 0
fi

echo "Found the following processes occupying port ${PORT}:"
echo "----------------------------------------"

# Display detailed process information
for pid in $PIDS; do
    if ps -p $pid > /dev/null 2>&1; then
        echo ""
        echo "PID: $pid"
        
        # Display process command
        CMD=$(ps -p $pid -o cmd= 2>/dev/null)
        echo "Command: $CMD"
        
        # Display process user
        USER=$(ps -p $pid -o user= 2>/dev/null)
        echo "User: $USER"
        
        # Display process start time
        STIME=$(ps -p $pid -o lstart= 2>/dev/null)
        echo "Start time: $STIME"
        
        # Display resource usage
        CPU=$(ps -p $pid -o %cpu= 2>/dev/null | tr -d ' ')
        MEM=$(ps -p $pid -o %mem= 2>/dev/null | tr -d ' ')
        echo "Resources: CPU ${CPU}%, MEM ${MEM}%"
        
        # Check if it's a training process
        if echo "$CMD" | grep -qE "server-A2.py|client-A.py"; then
            echo "⚠️  Warning: This is a training process!"
        fi
    else
        echo "PID: $pid (process no longer exists)"
    fi
done

echo ""
echo "=========================================="

# Ask if user wants to kill processes
read -p "Do you want to stop these processes? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Operation cancelled"
    exit 0
fi

echo ""
echo "Stopping processes..."
echo "----------------------------------------"

# Step 1: Gentle termination
SUCCESS=0
FAILED=0

for pid in $PIDS; do
    if ps -p $pid > /dev/null 2>&1; then
        echo -n "Sending TERM signal to PID $pid... "
        if kill $pid 2>/dev/null; then
            echo "✓"
            SUCCESS=$((SUCCESS + 1))
        else
            echo "✗ (may need root permissions)"
            FAILED=$((FAILED + 1))
        fi
    fi
done

if [ $FAILED -gt 0 ]; then
    echo ""
    echo "Some processes could not be stopped, may need root permissions"
    echo "Try: sudo $0 ${PORT}"
    exit 1
fi

echo ""
echo "Waiting for processes to terminate..."
sleep 2

# Check for remaining processes
echo ""
echo "Checking for remaining processes..."
REMAINING=""

if command -v lsof &> /dev/null; then
    REMAINING=$(lsof -ti :${PORT} 2>/dev/null)
fi

if [ -z "$REMAINING" ]; then
    for pid in $PIDS; do
        if ps -p $pid > /dev/null 2>&1; then
            REMAINING="$REMAINING $pid"
        fi
    done
fi

if [ -n "$REMAINING" ]; then
    echo "Found remaining processes, need to force termination"
    echo ""
    read -p "Force stop remaining processes? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        for pid in $REMAINING; do
            if ps -p $pid > /dev/null 2>&1; then
                echo -n "Forcing termination of PID $pid... "
                if kill -9 $pid 2>/dev/null; then
                    echo "✓"
                else
                    echo "✗"
                fi
            fi
        done
    fi
fi

echo ""
echo "=========================================="
echo "Final Check"
echo "=========================================="

# Final verification
sleep 1
FINAL_CHECK=""

if command -v lsof &> /dev/null; then
    FINAL_CHECK=$(lsof -ti :${PORT} 2>/dev/null)
fi

if [ -z "$FINAL_CHECK" ]; then
    echo "✓ Port ${PORT} has been released"
else
    echo "⚠️  Port ${PORT} is still occupied"
    echo "Occupying process PID: $FINAL_CHECK"
    echo ""
    echo "For forced cleanup, use root permissions:"
    echo "  sudo kill -9 $FINAL_CHECK"
fi

echo ""
echo "Operation complete"
