# Federated Pix2Pix Training System User Guide

This project provides a complete federated learning training system for distributed training of Pix2Pix models. This document will guide you step-by-step through building and running the training environment.

## Table of Contents

- [Quick Start](#quick-start)
- [Detailed Steps](#detailed-steps)
  - [Step 1: Build Project Directory Structure](#step-1-build-project-directory-structure)
  - [Step 2: Configure Server Training Script](#step-2-configure-server-training-script)
  - [Step 3: Configure Client Training Scripts](#step-3-configure-client-training-scripts)
  - [Step 4: Set Number of Clients](#step-4-set-number-of-clients)
  - [Step 5: Configure Federated Learning Port](#step-5-configure-federated-learning-port)
  - [Step 6: Start Training](#step-6-start-training)
  - [Step 7: Monitor Training Status](#step-7-monitor-training-status)
  - [Step 8: View Training Results](#step-8-view-training-results)
  - [Step 9: Test Model](#step-9-test-model)
  - [Step 10: Evaluate Model Performance (Optional)](#step-10-evaluate-model-performance-optional)
- [Additional Tools](#additional-tools)
- [Project Structure Explanation](#project-structure-explanation)
- [Script Reference](#script-reference)
- [Common Issues](#common-issues)

---

## Quick Start

```bash
# 1. Create project structure from template
cp -r federated_pix2pix_template/server ./
cp -r federated_pix2pix_template/client ./client1
cp -r federated_pix2pix_template/client ./client2
cp -r federated_pix2pix_template/client ./client3
cp -r federated_pix2pix_template/client ./client4

# 2. Configure training parameters (modify config files as needed)
vim server/scripts/train_server.sh
vim client1/scripts/train_client.sh
vim client2/scripts/train_client.sh
vim client3/scripts/train_client.sh
vim client4/scripts/train_client.sh

# 3. Set number of clients
vim scripts/config.sh  # Modify NUM_CLIENTS=4

# 4. Configure port (optional)
bash scripts/change_port.sh 5060

# 5. Start training
bash scripts/run_training.sh

# 6. Monitor training
bash scripts/check_status.sh

# 7. View training time
bash scripts/show_training_time.sh

# 8. Test model
bash scripts/run_test.sh
```

---

## Detailed Steps

### Step 1: Build Project Directory Structure

First, copy Server and Client directories from the `federated_pix2pix_template` template folder to the project root directory.

**Instructions:**

1. Copy Server directory:
```bash
cp -r federated_pix2pix_template/server ./
```

2. Copy and rename Client directories (create client1, client2, client3, client4 as needed):
```bash
cp -r federated_pix2pix_template/client ./client1
cp -r federated_pix2pix_template/client ./client2
cp -r federated_pix2pix_template/client ./client3
cp -r federated_pix2pix_template/client ./client4
```

**Resulting directory structure:**

```
your_project/
├── server/                      # Server main directory
│   ├── server-A2.py            # Server main program
│   ├── scripts/
│   │   └── train_server.sh     # Server training config script ⚠️ needs configuration
│   └── my_log/                 # Server log directory (auto-generated)
├── client1/                     # Client1 directory
│   ├── client-A.py             # Client main program
│   ├── scripts/
│   │   └── train_client.sh     # Client1 training config script ⚠️ needs configuration
│   └── my_log/                 # Client1 log directory (auto-generated)
├── client2/                     # Client2 directory
│   ├── client-A.py
│   ├── scripts/
│   │   └── train_client.sh     # Client2 training config script ⚠️ needs configuration
│   └── my_log/
├── client3/                     # Client3 directory
│   ├── client-A.py
│   ├── scripts/
│   │   └── train_client.sh     # Client3 training config script ⚠️ needs configuration
│   └── my_log/
├── client4/                     # Client4 directory
│   ├── client-A.py
│   ├── scripts/
│   │   └── train_client.sh     # Client4 training config script ⚠️ needs configuration
│   └── my_log/
├── scripts/                     # Management scripts directory
│   ├── config.sh               # Configuration file ⚠️ needs configuration
│   ├── run_training.sh         # Start training
│   ├── check_status.sh         # Check training status
│   ├── stop_training.sh        # Stop training
│   ├── show_training_time.sh   # View training time
│   ├── change_port.sh          # Modify communication port
│   ├── kill_port.sh            # Clean up occupied port
│   ├── kill_all_training.sh    # Emergency stop all training
│   ├── clean_logs.sh           # Clean log files
│   └── run_test.sh             # Test model
├── .tmp_wrappers/              # Temporary timer wrapper directory (auto-generated)
├── res/                        # Test results directory (auto-generated)
│   ├── images/                # Test generated images
│   └── index.html             # Visualization webpage
├── evaluate/                   # Evaluation tools directory
│   ├── run_evaluate.sh        # Evaluation script
│   ├── evaluate.py            # Evaluation core program
│   └── matrix/                # Evaluation results directory (auto-generated)
│       ├── res_all.csv        # Overall average results
│       ├── res_category.csv   # Category statistics results
│       └── res.csv            # Detailed results
├── training_pids.txt           # Training process PIDs (auto-generated)
└── training_times.txt          # Training time records (auto-generated)
```

---

### Step 2: Configure Server Training Script

Configure Server training parameters, **especially GPU ID and dataset path**.

**Instructions:**

Edit `server/scripts/train_server.sh` file:

```bash
vim server/scripts/train_server.sh
```

**Configuration example:**

```bash
set -ex
python -u server-A2.py \
    --dataroot ./datasets/cleanroom \    # ⚠️ Dataset path (important)
    --name cleanroom \                   # Experiment name
    --model pix2pix \                    # Model type
    --direction AtoB \                   # Conversion direction
    --batch_size 16 \                    # Batch size
    --lr 0.0002 \                        # Learning rate
    --display_id -1 \                    # Disable Visdom
    --lambda_L1 100 \                    # L1 loss weight
    --dataset_mode aligned \             # Dataset mode
    --n_epochs 10 \                      # Training epochs
    --n_epochs_decay 10 \                # Learning rate decay epochs
    --gpu_ids 3                          # ⚠️ GPU ID (important)
```

**Important parameter description:**

| Parameter | Description | Example |
|------|------|------|
| `--dataroot` | Dataset path (relative or absolute) | `./datasets/cleanroom` or `/data/cleanroom` |
| `--gpu_ids` | GPU IDs to use | `0`, `1`, `2,3` (multi-GPU) |
| `--batch_size` | Batch size (adjust based on VRAM) | `16`, `32`, `64` |
| `--n_epochs` | Fixed learning rate training epochs | `10`, `20` |
| `--n_epochs_decay` | Learning rate decay epochs | `10`, `20` |

---

### Step 3: Configure Client Training Scripts

Configure training parameters for **each Client**, **especially GPU ID and dataset path**.

**Instructions:**

Edit each client's training script separately:

```bash
vim client1/scripts/train_client.sh
vim client2/scripts/train_client.sh
vim client3/scripts/train_client.sh
vim client4/scripts/train_client.sh
```

**Configuration example (Client1):**

```bash
set -ex
python -u client-A.py \
    --dataroot ./datasets/cleanroom \    # ⚠️ Dataset path (important)
    --name cleanroom \
    --model pix2pix \
    --direction AtoB \
    --batch_size 16 \
    --lr 0.0002 \
    --display_id -1 \
    --lambda_L1 100 \
    --dataset_mode aligned \
    --n_epochs 10 \
    --n_epochs_decay 10 \
    --gpu_ids 0                          # ⚠️ GPU ID (important)
```

**Important notes:**

1. **Dataset path**: Each client can use different datasets (typical federated learning scenario)
   ```bash
   # Client1 uses dataset A
   --dataroot ./datasets/hospital_A
   
   # Client2 uses dataset B
   --dataroot ./datasets/hospital_B
   ```

2. **GPU allocation**: Allocate GPUs wisely to avoid VRAM overflow
   ```bash
   # Example: 4 clients using 2 GPUs
   client1: --gpu_ids 0
   client2: --gpu_ids 0
   client3: --gpu_ids 1
   client4: --gpu_ids 1
   
   # Or each client gets its own GPU
   client1: --gpu_ids 0
   client2: --gpu_ids 1
   client3: --gpu_ids 2
   client4: --gpu_ids 3
   ```

3. **Batch size**: Adjust based on GPU VRAM and sharing
   - Single GPU exclusive: `batch_size 32` or larger
   - Multi-process sharing: `batch_size 8` or `16`

---

### Step 4: Set Number of Clients

Specify the number of Clients the system will use in the configuration file.

**Instructions:**

Edit `scripts/config.sh` file:

```bash
vim scripts/config.sh
```

**Configuration example:**

```bash
# Number of clients
# Modify this number to change the number of clients in the system
# Note: After modification, ensure corresponding client directories are created (client1, client2, client3, ...)
NUM_CLIENTS=4
```

**Important notes:**

- Ensure `NUM_CLIENTS` value matches the actual number of created client directories
- Example: `NUM_CLIENTS=4` requires `client1`, `client2`, `client3`, `client4` directories to exist

---

### Step 5: Configure Federated Learning Port

Set the communication port between Flower Server and Clients (default: 5060).

**Instructions:**

Run port configuration script:

```bash
# Use default port 5060
bash scripts/change_port.sh 5060

# Or use custom port (if default port is occupied)
bash scripts/change_port.sh 8080
```

**Script functionality:**

- Automatically modifies port configuration in `server/server-A2.py`
- Automatically modifies port configuration in all clients' `client-A.py`
- Automatically backs up original files (`.bak` suffix)

**When to modify port:**

- Default port 5060 is occupied by another program
- Need to run multiple training instances simultaneously
- Server startup fails with "Port already in use" error

---

### Step 6: Start Training

Use management script to start Server and all Client training processes.

**Instructions:**

```bash
bash scripts/run_training.sh
```

**Script functionality:**

- Starts Server (first) and all Clients (sequentially, 1 second apart)
- Each process runs in an independent session (using `setsid nohup`)
- Automatically records each process's start time and PID
- Output logs saved to respective `my_log/train_YYYYMMDD_HHMMSS.txt` files
- Process information saved to `training_pids.txt`
- Time information saved to `training_times.txt`

**Output example:**

```
==========================================
Starting Training Processes
==========================================
Time: 2025-12-12 10:30:00

[10:30:00] Starting Server...
  → Server PID: 12345 (independent session)
  → Waiting 5 seconds for Server initialization...
[10:30:05] Starting Client1...
  → Client1 PID: 12346 (independent session)
[10:30:06] Starting Client2...
  → Client2 PID: 12347 (independent session)
[10:30:07] Starting Client3...
  → Client3 PID: 12348 (independent session)
[10:30:08] Starting Client4...
  → Client4 PID: 12349 (independent session)

Startup time: 8 seconds
==========================================
All processes started! Use the following command to check status:
  bash scripts/check_status.sh
```

**Important notes:**

- All processes run in background, closing terminal won't affect training
- Each process is completely independent, one crash won't affect others
- Log files update in real-time, can use `tail -f` to view

---

### Step 7: Monitor Training Status

Real-time monitoring of training process status and resource usage.

**Instructions:**

```bash
bash scripts/check_status.sh
```

**Output example:**

```
==========================================
Training Process Status Check
==========================================
Check time: 2025-12-12 12:45:30

Server (Bash PID 12345): ✓ Running
  └─ Python PID: 12350
     CPU: 3.2%, MEM: 2.8%
     Runtime: 2 hours 15 minutes 30 seconds
     Log: server/my_log/train_20251212_103000.txt

Client1 (Bash PID 12346): ✓ Running
  └─ Python PID: 12351
     CPU: 1450%, MEM: 2.5%
     Runtime: 2 hours 15 minutes 25 seconds
     Log: client1/my_log/train_20251212_103005.txt

Client2 (Bash PID 12347): ✓ Running
  └─ Python PID: 12352
     CPU: 1420%, MEM: 2.6%
     Runtime: 2 hours 15 minutes 24 seconds
     Log: client2/my_log/train_20251212_103006.txt

Client3 (Bash PID 12348): ✓ Running
  └─ Python PID: 12353
     CPU: 1380%, MEM: 2.4%
     Runtime: 2 hours 15 minutes 23 seconds
     Log: client3/my_log/train_20251212_103007.txt

Client4 (Bash PID 12349): ✓ Running
  └─ Python PID: 12354
     CPU: 1400%, MEM: 2.5%
     Runtime: 2 hours 15 minutes 22 seconds
     Log: client4/my_log/train_20251212_103008.txt

==========================================
Use 'tail -f <log file>' to view real-time logs
```

**View real-time logs:**

```bash
# View Server log
tail -f server/my_log/train_*.txt

# View specific Client log
tail -f client1/my_log/train_*.txt
tail -f client2/my_log/train_*.txt

# View multiple logs simultaneously (use tmux or multiple terminal windows)
```

**Monitor GPU usage:**

```bash
# Real-time GPU monitoring
watch -n 1 nvidia-smi

# View specific GPU
nvidia-smi -i 0
```

---

### Step 8: View Training Results

After training completes, view detailed training time statistics and results.

**Instructions:**

```bash
bash scripts/show_training_time.sh
```

**Output example:**

```
==========================================
Training Time Statistics Report
==========================================
Generation time: 2025-12-12 16:30:00

==========================================
1. Management Script Running Information
==========================================
Start time: 2025-12-12 10:30:00
Script startup time: 8 seconds

==========================================
2. Process Training Time Statistics
==========================================
【Server】
  Training start: 2025-12-12 10:30:00
  Training end: 2025-12-12 16:30:00
  Training duration: 21600 seconds
        = 6 hours 0 minutes 0 seconds

【Client1】
  Training start: 2025-12-12 10:30:05
  Training end: 2025-12-12 16:29:55
  Training duration: 21590 seconds
        = 5 hours 59 minutes 50 seconds

【Client2】
  Training start: 2025-12-12 10:30:06
  Training end: 2025-12-12 16:29:58
  Training duration: 21592 seconds
        = 5 hours 59 minutes 52 seconds

【Client3】
  Training start: 2025-12-12 10:30:07
  Training end: 2025-12-12 16:30:00
  Training duration: 21593 seconds
        = 5 hours 59 minutes 53 seconds

【Client4】
  Training start: 2025-12-12 10:30:08
  Training end: 2025-12-12 16:29:59
  Training duration: 21591 seconds
        = 5 hours 59 minutes 51 seconds

==========================================
3. Overall Statistics
==========================================
Completed processes: 5/5
Total training time: 107966 seconds (approximately 30 hours)
Average training time: 21593 seconds (approximately 6 hours)
```

**If training is not complete:**

Script will display current runtime duration:

```
【Client3】
  Status: Training or incomplete
  Runtime: 4 hours 32 minutes 15 seconds
```

---

### Step 9: Test Model

After training completes, use test script to evaluate model performance.

**Instructions:**

1. Modify Server's test configuration as needed:
```bash
vim server/scripts/test_server.sh
```

Configuration example:
```bash
# Modify test parameters
--dataroot ./datasets/cleanroom    # Test dataset path
--results_dir ./results            # Test results save path
--checkpoints_dir ./checkpoints    # Model checkpoint path
--epoch latest                     # Which epoch model to use
```

2. Run test script:
```bash
bash scripts/run_test.sh
```

**Script functionality:**

- Automatically loads trained model
- Runs inference on test dataset
- Generates test result images
- Results saved to `res/` directory

**Test results directory structure:**

```
res/
├── images/                    # Generated images
│   ├── 001_real_A.png        # Input image
│   ├── 001_fake_B.png        # Generated image
│   ├── 001_real_B.png        # Ground Truth
│   ├── 002_real_A.png
│   └── ...
└── index.html                 # Visualization webpage
```

**View test results:**

```bash
# Open visualization webpage in browser
firefox res/index.html

# Or directly view images
ls res/images/
```

---

### Step 10: Evaluate Model Performance (Optional)

After testing completes, use evaluation script to calculate detailed performance metrics (SSIM, IoU, Accuracy, etc.).

**Instructions:**

1. Ensure test results are generated in `res/images/` directory
2. Run evaluation script from project root directory:

```bash
bash evaluate/run_evaluate.sh
```

**Script functionality:**

- Automatically reads test results from `res/images/` directory
- Calculates multiple evaluation metrics:
  - **L1 loss**: Pixel-level mean absolute error
  - **AP (Average Precision)**: Average precision
  - **IoU (Intersection over Union)**: Intersection over union
  - **Accuracy**: Segmentation accuracy
  - **Precision/Recall/F1-score**: Precision, recall, F1 score
  - **SSIM (Structural Similarity)**: Structural similarity index
- Generates three result files:
  - `res_all.csv`: Overall average results
  - `res_category.csv`: Category-wise statistics
  - `res.csv`: Detailed results for each image
- Results saved to `evaluate/matrix/` directory

**Custom evaluation options:**

Edit `evaluate/run_evaluate.sh` file:

```bash
# 1. Modify image path
IMAGE_PATH="res/images"  # Default is res/images

# 2. Modify category list (based on your dataset)
CATEGORIES="DTGAP ETE FLG TCL TGAP TTGAP UL"

# 3. Choose which results to generate (by commenting/uncommenting examples)
# Script includes 9 examples, default enables example 5 (generate overall average + category results)
# To use other examples, comment out example 5 and uncomment the desired example

# Example 1: Generate all results (overall average + category + detailed)
# Example 2: Only generate overall average results
# Example 3: Only generate category results
# Example 4: Only generate detailed results
# Example 5: Generate overall average + category results ← Default enabled
# Example 6: Generate overall average + detailed results
# Example 7: Generate category + detailed results
# Example 8: Use custom category list
# Example 9: Full command (all parameters)
```

**How to switch examples:**

Open `evaluate/run_evaluate.sh`, find corresponding example code block, comment out currently enabled example, uncomment desired example:

```bash
# Comment out example 5 (add # at line start)
# echo -e "${GREEN}Generating overall + category results...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --all --category

# Uncomment example 1 (remove # at line start)
echo -e "${GREEN}[Example 1] Generating all results...${NC}"
python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH
```

**Evaluation result examples:**

`evaluate/matrix/res_all.csv` (overall average):
```
L1,AP,IoU,Accuracy,Precision,Recall,F1_score,SSIM
12345.67,0.8523,0.7234,0.9012,0.8765,0.8456,0.8608,0.9123
```

`evaluate/matrix/res_category.csv` (by category):
```
Category,L1,AP,IoU,Accuracy,Precision,Recall,F1_score,SSIM
DTGAP,11234.5,0.8612,0.7345,0.9123,0.8856,0.8567,0.8710,0.9234
ETE,13456.7,0.8434,0.7123,0.8901,0.8674,0.8345,0.8506,0.9012
...
```

**Important notes:**

- Evaluation script uses multiprocessing for parallel computation, relatively fast
- Ensure test results contain `*_real_B.png` and `*_fake_B.png` file pairs
- If your dataset has custom categories, need to modify `CATEGORIES` variable

---

## Additional Tools

### Stop Training

**Scenario:** Need to terminate training early

**Instructions:**

```bash
# Normal stop training (recommended)
bash scripts/stop_training.sh

# Emergency stop all training processes (if above script fails)
bash scripts/kill_all_training.sh
```

**Function description:**

- `stop_training.sh`: Normally stops processes based on PID file, displays total runtime
- `kill_all_training.sh`: Finds and forcefully stops all training-related processes (doesn't rely on PID file)

---

### Clean Up Occupied Port

**Scenario:** Server startup fails, port occupied

**Instructions:**

```bash
# Clean up specified port (e.g., 5060)
bash scripts/kill_port.sh 5060

# If root permissions needed
sudo bash scripts/kill_port.sh 5060
```

**Function description:**

- Finds all processes occupying specified port
- Displays detailed process information (PID, command, user, resource usage)
- Gentle termination (SIGTERM) → Forced termination (SIGKILL)
- Verifies port is successfully released

**Typical usage scenario:**

```bash
# 1. Server startup fails, port occupied
bash scripts/kill_port.sh 5060

# 2. Restart training
bash scripts/run_training.sh
```

---

### Clean Log Files

**Scenario:** Clean old log files before new training

**Instructions:**

```bash
bash scripts/clean_logs.sh
```

**Function description:**

- Cleans all log files in `my_log/` directories
- Deletes `training_pids.txt` and `training_times.txt`
- Cleans temporary files in `.tmp_wrappers/` directory

**Important notes:**

- This operation is irreversible, ensure important logs are backed up
- Recommended only before starting new training

---

## Project Structure Explanation

### `.tmp_wrappers/` Directory

This is an auto-generated directory for storing timing wrapper scripts during training.

**Directory contents:**

```
.tmp_wrappers/
├── server_wrapper_20251212_103000.sh      # Server timing wrapper
├── client1_wrapper_20251212_103005.sh     # Client1 timing wrapper
├── client2_wrapper_20251212_103006.sh     # Client2 timing wrapper
├── client3_wrapper_20251212_103007.sh     # Client3 timing wrapper
└── client4_wrapper_20251212_103008.sh     # Client4 timing wrapper
```

**How it works:**

1. `run_training.sh` automatically generates wrapper scripts on startup
2. Wrapper script records training start time
3. Wrapper calls actual training script (`train_server.sh` or `train_client.sh`)
4. After training ends, wrapper records end time and calculates duration
5. Time data written to `training_times.txt` file

**Wrapper example:**

```bash
#!/bin/bash
COMPONENT="client1"
TIME_FILE="/path/to/training_times.txt"

# Record training start time
TRAIN_START=$(date +%s)
echo "CLIENT1_TRAIN_START=$TRAIN_START" >> "$TIME_FILE"

# Execute actual training script
cd /path/to/client1
bash scripts/train_client.sh

# Record training end time and calculate duration
TRAIN_END=$(date +%s)
TRAIN_ELAPSED=$((TRAIN_END - TRAIN_START))
echo "CLIENT1_TRAIN_END=$TRAIN_END" >> "$TIME_FILE"
echo "CLIENT1_TRAIN_ELAPSED=$TRAIN_ELAPSED" >> "$TIME_FILE"
```

**Important features:**

- **Does not modify original training script**: All timing logic in wrapper, original script remains unchanged
- **Auto-cleanup**: Can be deleted after training, won't affect next run
- **Accurate timing**: Records actual training start and end times

---

### `training_times.txt` File

File storing training time information, automatically generated and updated by system.

**File format:**

```bash
# Script startup information
SCRIPT_START_TIME=1702363800         # Management script start timestamp
SCRIPT_LAUNCH_ELAPSED=8              # Time to start all processes (seconds)

# Process start times (for calculating runtime)
SERVER_START_TIME=1702363800
CLIENT1_START_TIME=1702363805
CLIENT2_START_TIME=1702363806
CLIENT3_START_TIME=1702363807
CLIENT4_START_TIME=1702363808

# Training time statistics (appended after training completes)
SERVER_TRAIN_START=1702363800
SERVER_TRAIN_END=1702385400
SERVER_TRAIN_ELAPSED=21600
SERVER_TRAIN_FORMATTED="6 hours 0 minutes 0 seconds"

CLIENT1_TRAIN_START=1702363805
CLIENT1_TRAIN_END=1702385395
CLIENT1_TRAIN_ELAPSED=21590
CLIENT1_TRAIN_FORMATTED="5 hours 59 minutes 50 seconds"

# ... other client training time statistics
```

**Usage:**

- `check_status.sh`: Real-time calculation of runtime duration
- `show_training_time.sh`: Generate training time statistics report
- `stop_training.sh`: Display total runtime duration

---

## Script Reference

### Training Management Scripts

| Script | Function | Usage Scenario |
|------|------|----------|
| `run_training.sh` | Start training | Begin new training task |
| `check_status.sh` | Check status | Monitor training progress and resource usage |
| `stop_training.sh` | Stop training | Normally stop training |
| `show_training_time.sh` | View training time | View statistics after training completes |

### Utility Tool Scripts

| Script | Function | Usage Scenario |
|------|------|----------|
| `change_port.sh` | Modify communication port | Port conflict or multi-instance training |
| `kill_port.sh` | Clean up occupied port | Server startup fails |
| `kill_all_training.sh` | Emergency stop | When `stop_training.sh` fails |
| `clean_logs.sh` | Clean logs | Clean up before starting new training |
| `run_test.sh` | Test model | Evaluate trained model |

### Configuration Files

| File | Description | When to Modify |
|------|------|----------|
| `scripts/config.sh` | Client count configuration | When creating project |
| `server/scripts/train_server.sh` | Server training parameters | When creating project |
| `client*/scripts/train_client.sh` | Client training parameters | When creating project |
| `server/scripts/test_server.sh` | Server test parameters | After training completes |

### Evaluation Tools

| Script | Function | Usage Scenario |
|------|------|----------|
| `evaluate/run_evaluate.sh` | Run evaluation | Evaluate performance after testing completes |
| `evaluate/evaluate.py` | Evaluation core script | Calculate various performance metrics |



## License

This project is licensed under the Apache License 2.0. See [LICENSE](LICENSE) file for details.

**Last updated:** 2025-12-12
