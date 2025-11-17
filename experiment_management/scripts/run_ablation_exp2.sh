#!/bin/bash
# 运行消融实验2的脚本

cd /root/autodl-tmp/SegFormer-master

# 激活conda环境
source ~/miniconda3/etc/profile.d/conda.sh
conda activate segformer

# 清理GPU缓存
python -c "import torch; torch.cuda.empty_cache(); print('GPU缓存已清理')"

# 设置CUDA环境变量（用于调试）
export CUDA_LAUNCH_BLOCKING=0

# 运行训练
WORK_DIR="work_dirs/coco2017_ablation_exp2_lr0.00006_embed256_drop0.0_segformer_b1"
CHECKPOINT="$WORK_DIR/iter_148000.pth"
CONFIG="local_configs/segformer/B1/segformer.b1.512x512.cocostuff2017.160k.ablation_exp2.py"

echo "=========================================="
echo "恢复训练: ablation_exp2"
echo "检查点: $CHECKPOINT"
echo "=========================================="

python tools/train.py $CONFIG \
    --work-dir $WORK_DIR \
    --resume-from $CHECKPOINT \
    2>&1 | tee -a $WORK_DIR/training.log

echo ""
echo "训练完成！"

