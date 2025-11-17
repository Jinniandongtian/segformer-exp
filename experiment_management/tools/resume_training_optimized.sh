#!/bin/bash
# 使用优化配置重新开始训练

cd /root/autodl-tmp/SegFormer-master

echo "=========================================="
echo "使用优化配置重新开始训练"
echo "=========================================="

# 激活conda环境
source $(conda info --base)/etc/profile.d/conda.sh
conda activate segformer

# 检查最新检查点
LATEST_CKPT=$(ls -t work_dirs/baseline_b1_ade20k/iter_*.pth 2>/dev/null | head -1)

if [ -n "$LATEST_CKPT" ]; then
    LATEST_ITER=$(basename $LATEST_CKPT | sed 's/iter_\([0-9]*\)\.pth/\1/')
    echo "发现检查点: $LATEST_CKPT (迭代 $LATEST_ITER)"
    echo ""
    echo "选择恢复方式:"
    echo "  1. 从检查点恢复训练 (--resume-from)"
    echo "  2. 从头开始训练（使用优化配置）"
    echo ""
    read -p "请选择 (1/2，默认1): " choice
    choice=${choice:-1}
    
    if [ "$choice" == "1" ]; then
        echo ""
        echo "从检查点恢复训练..."
        python tools/train.py \
            local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
            --work-dir work_dirs/baseline_b1_ade20k \
            --resume-from "$LATEST_CKPT" \
            2>&1 | tee -a work_dirs/baseline_b1_ade20k/training.log
    else
        echo ""
        echo "从头开始训练（使用优化配置）..."
        python tools/train.py \
            local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
            --work-dir work_dirs/baseline_b1_ade20k_optimized \
            2>&1 | tee work_dirs/baseline_b1_ade20k_optimized/training.log
    fi
else
    echo "未找到检查点，从头开始训练..."
    python tools/train.py \
        local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
        --work-dir work_dirs/baseline_b1_ade20k_optimized \
        2>&1 | tee work_dirs/baseline_b1_ade20k_optimized/training.log
fi

