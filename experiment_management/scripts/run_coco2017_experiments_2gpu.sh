#!/bin/bash
# 在2个GPU上运行COCO2017实验
# 用法: ./run_coco2017_experiments_2gpu.sh [exp1] [exp2]
# 示例: ./run_coco2017_experiments_2gpu.sh baseline lr_exp1
# 如果不提供参数，默认运行 baseline 和 lr_exp1

# 获取项目根目录（脚本在experiment_management/scripts/，需要回到项目根目录）
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$PROJECT_ROOT" || exit 1

echo "=========================================="
echo "COCO2017 实验 - 2 GPU配置"
echo "=========================================="
echo ""
echo "项目根目录: $PROJECT_ROOT"
echo ""

# 检查GPU数量
GPU_COUNT=$(nvidia-smi --list-gpus | wc -l)
if [ "$GPU_COUNT" -lt 2 ]; then
    echo "❌ 错误: 检测到 $GPU_COUNT 个GPU，需要至少2个GPU"
    exit 1
fi

echo "✅ 检测到 $GPU_COUNT 个GPU"
echo ""

# 实验配置 - 可以从命令行参数获取，或使用默认值
if [ $# -ge 2 ]; then
    EXP1="$1"
    EXP2="$2"
else
    # 默认运行 baseline 和 lr_exp1
    EXP1="baseline"
    EXP2="lr_exp1"
    echo "使用默认实验配置:"
    echo "  - $EXP1 (基准实验)"
    echo "  - $EXP2 (学习率实验1)"
    echo ""
fi

GPU1=0
GPU2=1

# COCO2017配置文件路径
COCO2017_CONFIG="$PROJECT_ROOT/experiment_management/configs/coco2017_experiments_config.json"

echo "COCO2017实验配置:"
echo "  - $EXP1 将在 GPU $GPU1 上运行"
echo "  - $EXP2 将在 GPU $GPU2 上运行"
echo ""

# 检查实验配置是否存在
check_experiment() {
    local exp_key=$1
    local config_file="$COCO2017_CONFIG"
    local output=$(python3 -c "
import json
import sys
from pathlib import Path
config_file = Path('$config_file')
try:
    with open(config_file) as f:
        data = json.load(f)
        if '$exp_key' not in data['experiments']:
            print('❌ 找不到实验配置: $exp_key', file=sys.stderr)
            sys.exit(1)
        exp_data = data['experiments']['$exp_key']
        print('✅ 实验: $exp_key')
        print('   描述: ' + exp_data.get('description', ''))
        print('   配置: ' + exp_data.get('config', ''))
        print('   工作目录: ' + exp_data.get('work_dir', ''))
except Exception as e:
    print(f'❌ 检查配置时出错: {e}', file=sys.stderr)
    sys.exit(1)
" 2>&1)
    
    local exit_code=$?
    echo "$output"
    
    if [ $exit_code -ne 0 ]; then
        echo "❌ 实验配置检查失败: $exp_key"
        return 1
    fi
    return 0
}

echo "检查实验配置..."
check_experiment "$EXP1" || exit 1
check_experiment "$EXP2" || exit 1
echo ""

# 获取conda环境路径
CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/miniconda3")

echo "=========================================="
echo "开始训练COCO2017实验..."
echo "=========================================="
echo ""

# 启动第一个实验（GPU 0）
echo "🚀 启动 $EXP1 在 GPU $GPU1..."
nohup bash -c "
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
export CUDA_VISIBLE_DEVICES=$GPU1
cd $PROJECT_ROOT
python experiment_management/scripts/train_experiment.py $EXP1 $COCO2017_CONFIG
if [ \$? -eq 0 ]; then
    echo ''
    echo '=========================================='
    echo '训练完成，开始保存结果...'
    echo '=========================================='
    python experiment_management/scripts/save_single_experiment.py $EXP1 $COCO2017_CONFIG
    echo '✅ 实验 $EXP1 完成并已保存结果'
else
    echo '❌ 实验 $EXP1 训练失败'
fi
" > /tmp/coco2017_${EXP1}.log 2>&1 &
PID1=$!
echo "  PID: $PID1"
echo "  日志: /tmp/coco2017_${EXP1}.log"
echo ""

# 等待几秒
sleep 3

# 启动第二个实验（GPU 1）
echo "🚀 启动 $EXP2 在 GPU $GPU2..."
nohup bash -c "
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
export CUDA_VISIBLE_DEVICES=$GPU2
cd $PROJECT_ROOT
python experiment_management/scripts/train_experiment.py $EXP2 $COCO2017_CONFIG
if [ \$? -eq 0 ]; then
    echo ''
    echo '=========================================='
    echo '训练完成，开始保存结果...'
    echo '=========================================='
    python experiment_management/scripts/save_single_experiment.py $EXP2 $COCO2017_CONFIG
    echo '✅ 实验 $EXP2 完成并已保存结果'
else
    echo '❌ 实验 $EXP2 训练失败'
fi
" > /tmp/coco2017_${EXP2}.log 2>&1 &
PID2=$!
echo "  PID: $PID2"
echo "  日志: /tmp/coco2017_${EXP2}.log"
echo ""

echo "=========================================="
echo "✅ 训练已启动！"
echo "=========================================="
echo ""
echo "进程信息:"
echo "  $EXP1 PID: $PID1 (GPU $GPU1)"
echo "  $EXP2 PID: $PID2 (GPU $GPU2)"
echo ""
echo "查看训练状态:"
echo "  ps aux | grep train_experiment"
echo ""
echo "查看GPU使用:"
echo "  watch -n 1 nvidia-smi"
echo ""
echo "查看训练日志:"
echo "  tail -f /tmp/coco2017_${EXP1}.log"
echo "  tail -f /tmp/coco2017_${EXP2}.log"
echo ""
echo "查看训练工作目录日志:"
echo "  tail -f work_dirs/coco2017_${EXP1}_*/training.log"
echo "  tail -f work_dirs/coco2017_${EXP2}_*/training.log"
echo ""
echo "停止训练:"
echo "  kill $PID1 $PID2"
echo ""
echo "=========================================="
echo "注意: 训练完成后会自动保存结果到 experiment_results/"
echo "=========================================="




