#!/bin/bash
# 在2个GPU上恢复两个实验的训练
# 用法: ./resume_training_2gpu.sh

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

echo "=========================================="
echo "恢复训练 - 2 GPU配置"
echo "=========================================="
echo ""

# 检查GPU数量
GPU_COUNT=$(nvidia-smi --list-gpus | wc -l)
if [ "$GPU_COUNT" -lt 2 ]; then
    echo "❌ 错误: 检测到 $GPU_COUNT 个GPU，需要至少2个GPU"
    exit 1
fi

echo "✅ 检测到 $GPU_COUNT 个GPU"
echo ""

# 实验配置
EXP1="lr_exp1"
EXP2="lr_exp2"
GPU1=0
GPU2=1

echo "实验配置:"
echo "  - $EXP1 将在 GPU $GPU1 上运行"
echo "  - $EXP2 将在 GPU $GPU2 上运行"
echo ""

# 检查检查点
check_checkpoint() {
    local exp_key=$1
    local work_dir=$(python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(data['experiments']['$exp_key']['work_dir'])
" 2>/dev/null)
    
    if [ -z "$work_dir" ]; then
        echo "❌ 找不到实验 $exp_key 的配置"
        return 1
    fi
    
    work_dir="work_dirs/$(basename $work_dir)"
    latest_ckpt=$(ls -t "$work_dir"/iter_*.pth 2>/dev/null | head -1)
    
    if [ -z "$latest_ckpt" ]; then
        echo "❌ 实验 $exp_key 没有检查点"
        return 1
    fi
    
    iter=$(basename "$latest_ckpt" | sed 's/iter_\([0-9]*\)\.pth/\1/')
    echo "✅ $exp_key: 将从未检查点 iter_$iter.pth 恢复"
    return 0
}

echo "检查检查点..."
check_checkpoint "$EXP1" || exit 1
check_checkpoint "$EXP2" || exit 1
echo ""

# 获取conda环境路径
CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/miniconda3")

echo "=========================================="
echo "开始恢复训练..."
echo "=========================================="
echo ""

# 启动第一个实验（GPU 0）
echo "🚀 启动 $EXP1 在 GPU $GPU1..."
nohup bash -c "
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
export CUDA_VISIBLE_DEVICES=$GPU1
cd $(pwd)
python experiment_management/scripts/train_experiment.py $EXP1 > /tmp/${EXP1}_resume.log 2>&1
" &
PID1=$!
echo "  PID: $PID1"
echo "  日志: /tmp/${EXP1}_resume.log"
echo ""

# 等待几秒
sleep 3

# 启动第二个实验（GPU 1）
echo "🚀 启动 $EXP2 在 GPU $GPU2..."
nohup bash -c "
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
export CUDA_VISIBLE_DEVICES=$GPU2
cd $(pwd)
python experiment_management/scripts/train_experiment.py $EXP2 > /tmp/${EXP2}_resume.log 2>&1
" &
PID2=$!
echo "  PID: $PID2"
echo "  日志: /tmp/${EXP2}_resume.log"
echo ""

echo "=========================================="
echo "✅ 训练已启动！"
echo "=========================================="
echo ""
echo "查看训练状态:"
echo "  ps aux | grep train_experiment"
echo ""
echo "查看GPU使用:"
echo "  watch -n 1 nvidia-smi"
echo ""
echo "查看训练日志:"
echo "  tail -f work_dirs/ade20k_${EXP1}_*/training.log"
echo "  tail -f work_dirs/ade20k_${EXP2}_*/training.log"
echo ""
echo "停止训练:"
echo "  kill $PID1 $PID2"
echo ""


