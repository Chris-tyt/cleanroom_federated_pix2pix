set -ex
python -u server-A2.py \
    --dataroot ./datasets/cleanroom \
    --name cleanroom --model pix2pix \
    --direction AtoB \
    --batch_size 16 \
    --lr 0.0002 \
    --display_id -1 \
    --lambda_L1 100 \
    --dataset_mode aligned \
    --n_epochs 10 \
    --n_epochs_decay 10 \
    --gpu_ids 3