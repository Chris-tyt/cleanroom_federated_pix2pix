set -ex

# clear previous test results
echo "Cleaning previous test results..."
rm -rf ./results/cleanroom/test

# test
python -u test_global.py \
    --dataroot ./datasets/cleanroom \
    --name cleanroom \
    --model pix2pix \
    --direction AtoB \
    --dataset_mode aligned \
    --gpu_ids 3 \
    --num_threads 8 \
    --batch_size 8 \
    --num_test 2005