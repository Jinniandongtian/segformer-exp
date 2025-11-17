#!/bin/bash
# 在单个GPU上恢复单个实验的训练
# 用法: ./resume_training_single_gpu.sh <experiment_key> <gpu_id>
# 示例: ./resume_training_single_gpu.sh lr_exp1 0

if [ $# -lt 2 ]; then
    echo "用法: $0 <experiment_key> <gpu_id>"
    echo "示例: $0 lr_exp1 0"
    echo "示例: $0 lr_exp2 1"
    exit 1
fi

EXP_KEY=$1
GPU_ID=$2

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

echo "=========================================="
echo "恢复训练 - 单GPU配置"
echo "=========================================="
echo ""
echo "实验: $EXP_KEY"
echo "GPU: $GPU_ID"
echo ""

# 检查GPU
GPU_COUNT=$(nvidia-smi --list-gpus | wc -l)
if [ "$GPU_ID" -ge "$GPU_COUNT" ]; then
    echo "❌ 错误: GPU $GPU_ID 不存在（只有 $GPU_COUNT 个GPU）"
    exit 1
fi

# 检查检查点
work_dir=$(python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(data['experiments']['$EXP_KEY']['work_dir'])
" 2>/dev/null)

if [ -z "$work_dir" ]; then
    echo "❌ 找不到实验 $EXP_KEY 的配置"
    exit 1
fi

work_dir="work_dirs/$(basename $work_dir)"
latest_ckpt=$(ls -t "$work_dir"/iter_*.pth 2>/dev/null | head -1)

if [ -z "$latest_ckpt" ]; then
    echo "❌ 实验 $EXP_KEY 没有检查点"
    exit 1
fi

iter=$(basename "$latest_ckpt" | sed 's/iter_\([0-9]*\)\.pth/\1/')
echo "✅ 将从未检查点 iter_$iter.pth 恢复"
echo ""

# 获取conda环境路径
CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/miniconda3")

echo "=========================================="
echo "开始恢复训练..."
echo "=========================================="
echo ""

# 启动训练
export CUDA_VISIBLE_DEVICES=$GPU_ID
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
python experiment_management/scripts/train_experiment.py $EXP_KEY


