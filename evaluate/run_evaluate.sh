#!/bin/bash

# Evaluation script - run from project root directory
# Usage: bash evaluate/run_evaluate.sh

# Color definitions
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Image Generation Evaluation Script   ${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Get script directory (evaluate folder)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Set image path (default is res/images folder in project root)
IMAGE_PATH="res/images"

# Set category list (modify according to your dataset)
CATEGORIES="DTGAP ETE FLG TCL TGAP TTGAP UL"

# ============================================
# Example 1: Generate all results (default behavior)
# ============================================
# echo -e "${GREEN}[Example 1] Generating all results...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH
# echo -e "${YELLOW}Generated: res_all.csv, res_category.csv, res.csv${NC}\n"

# ============================================
# Example 2: Generate only overall average results
# ============================================
# echo -e "${GREEN}[Example 2] Generating overall average results only...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --all
# echo -e "${YELLOW}Generated: res_all.csv${NC}\n"

# ============================================
# Example 3: Generate only category results
# ============================================
# echo -e "${GREEN}[Example 3] Generating category results only...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --category
# echo -e "${YELLOW}Generated: res_category.csv${NC}\n"

# ============================================
# Example 4: Generate only detailed results
# ============================================
# echo -e "${GREEN}[Example 4] Generating detailed results only...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --detailed
# echo -e "${YELLOW}Generated: res.csv${NC}\n"

# ============================================
# Example 5: Generate overall average + category results (default enabled)
# ============================================
echo -e "${GREEN}Generating overall + category results...${NC}"
python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --all --category
echo -e "${YELLOW}Generated: res_all.csv, res_category.csv${NC}\n"

# ============================================
# Example 6: Generate overall average + detailed results
# ============================================
# echo -e "${GREEN}[Example 6] Generating overall + detailed results...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --all --detailed
# echo -e "${YELLOW}Generated: res_all.csv, res.csv${NC}\n"

# ============================================
# Example 7: Generate category + detailed results
# ============================================
# echo -e "${GREEN}[Example 7] Generating category + detailed results...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --category --detailed
# echo -e "${YELLOW}Generated: res_category.csv, res.csv${NC}\n"

# ============================================
# Example 8: Use custom category list
# ============================================
# echo -e "${GREEN}[Example 8] Generating results with custom categories...${NC}"
# python "$SCRIPT_DIR/evaluate.py" --path $IMAGE_PATH --category --categories $CATEGORIES
# echo -e "${YELLOW}Generated: res_category.csv with custom categories${NC}\n"

# ============================================
# Example 9: Full command - all parameters
# ============================================
# echo -e "${GREEN}[Example 9] Full command with all flags...${NC}"
# python "$SCRIPT_DIR/evaluate.py" \
#     --path $IMAGE_PATH \
#     --all \
#     --category \
#     --detailed \
#     --categories $CATEGORIES
# echo -e "${YELLOW}Generated: All files with custom categories${NC}\n"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Evaluation Complete!   ${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "Results saved in: ${GREEN}evaluate/matrix/${NC}"

