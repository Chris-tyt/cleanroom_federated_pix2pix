#!/bin/bash

# ========================================
# Training Configuration File
# ========================================
# This configuration file defines the number of clients in the training system
# All training management scripts will read this configuration

# Number of clients
# Modify this number to change the number of clients in the system
# Note: After modification, ensure corresponding client directories are created (client1, client2, client3, ...)
NUM_CLIENTS=4

# ========================================
# Configuration Validation
# ========================================
if [ "$NUM_CLIENTS" -lt 1 ]; then
    echo "Error: NUM_CLIENTS must be at least 1"
    exit 1
fi

if ! [[ "$NUM_CLIENTS" =~ ^[0-9]+$ ]]; then
    echo "Error: NUM_CLIENTS must be a positive integer"
    exit 1
fi

