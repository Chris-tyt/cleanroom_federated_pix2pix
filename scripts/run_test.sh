#!/bin/bash
set -e

# 获取脚本所在目录的上级目录（test_TGAP_2）
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "=========================================="
echo "Starting Test Process"
echo "Root Directory: ${SCRIPT_DIR}"
echo "=========================================="

# 进入 server 目录
cd "${SCRIPT_DIR}/server"

echo ""
echo "Step 1: Running test on server..."
echo "Executing: ./scripts/test_server.sh"
echo "------------------------------------------"

# 运行测试脚本
bash ./scripts/test_server.sh

echo ""
echo "Step 2: Test completed, copying results..."
echo "------------------------------------------"

# 源目录：测试结果所在位置
SOURCE_DIR="${SCRIPT_DIR}/server/results/cleanroom/test"
IMAGES_DIR="${SOURCE_DIR}/images"
INDEX_FILE="${SOURCE_DIR}/index.html"

# 目标目录：根目录下的 res 文件夹
DEST_DIR="${SCRIPT_DIR}/res"
DEST_IMAGES_DIR="${DEST_DIR}/images"

# 检查源文件是否存在
if [ ! -d "${IMAGES_DIR}" ]; then
    echo "Error: Images directory not found at ${IMAGES_DIR}"
    exit 1
fi

if [ ! -f "${INDEX_FILE}" ]; then
    echo "Warning: index.html not found at ${INDEX_FILE}"
fi

# 清空并创建目标目录
if [ -d "${DEST_DIR}" ]; then
    echo "Cleaning existing results directory: ${DEST_DIR}"
    rm -rf "${DEST_DIR}"
fi

echo "Creating destination directory: ${DEST_DIR}"
mkdir -p "${DEST_DIR}"
mkdir -p "${DEST_IMAGES_DIR}"

# 复制 images 文件夹
echo "Copying images from ${IMAGES_DIR} to ${DEST_IMAGES_DIR}"
cp -r "${IMAGES_DIR}"/* "${DEST_IMAGES_DIR}/"

# 复制 index.html
if [ -f "${INDEX_FILE}" ]; then
    echo "Copying index.html to ${DEST_DIR}"
    cp "${INDEX_FILE}" "${DEST_DIR}/"
fi

echo ""
echo "=========================================="
echo "Test Completed Successfully!"
echo "=========================================="
echo "Results have been copied to: ${DEST_DIR}"
echo "  - Images: ${DEST_IMAGES_DIR}"
echo "  - Index: ${DEST_DIR}/index.html"
echo ""
echo "Total images copied: $(ls -1 ${DEST_IMAGES_DIR} | wc -l)"
echo "=========================================="

