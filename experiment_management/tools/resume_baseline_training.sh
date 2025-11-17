#!/bin/bash
# 恢复基准实验训练

cd /root/autodl-tmp/SegFormer-master

echo "=========================================="
echo "恢复基准实验训练"
echo "=========================================="

WORK_DIR="work_dirs/ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1"
CONFIG_FILE="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py"

# 查找最新检查点
LATEST_CKPT=$(ls -t ${WORK_DIR}/iter_*.pth 2>/dev/null | head -1)

if [ -z "$LATEST_CKPT" ]; then
    echo "⚠️  未找到检查点，从头开始训练"
    RESUME_FROM=""
else
    echo "找到检查点: $LATEST_CKPT"
    echo "从检查点恢复训练..."
    RESUME_FROM="--resume-from $LATEST_CKPT"
fi

# 激活conda环境并训练
source $(conda info --base)/etc/profile.d/conda.sh
conda activate segformer

echo ""
echo "开始训练..."
echo ""

python tools/train.py \
    ${CONFIG_FILE} \
    --work-dir ${WORK_DIR} \
    ${RESUME_FROM} \
    2>&1 | tee -a ${WORK_DIR}/training.log

