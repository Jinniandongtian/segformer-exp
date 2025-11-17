#!/bin/bash
# 停止当前训练并使用 nohup 在后台重新启动
# 用法: ./restart_training_background.sh

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

echo "=========================================="
echo "在后台重新启动训练"
echo "=========================================="
echo ""

# 停止当前训练进程
echo "1. 停止当前训练进程..."
TRAIN_PIDS=$(ps aux | grep "train_experiment.py" | grep -v grep | awk '{print $2}')

if [ -n "$TRAIN_PIDS" ]; then
    echo "找到以下训练进程:"
    for pid in $TRAIN_PIDS; do
        exp=$(ps -p $pid -o args= 2>/dev/null | grep -oP "lr_exp[12]")
        echo "  PID: $pid - 实验: $exp"
    done
    echo ""
    echo "正在停止..."
    for pid in $TRAIN_PIDS; do
        kill $pid 2>/dev/null
    done
    sleep 3
    
    # 检查是否还有残留进程
    REMAINING=$(ps aux | grep "train.py.*lr_exp" | grep -v grep | wc -l)
    if [ "$REMAINING" -gt 0 ]; then
        echo "⚠️  仍有 $REMAINING 个训练进程在运行，强制停止..."
        pkill -f "train.py.*lr_exp"
        sleep 2
    fi
else
    echo "没有找到运行中的训练进程"
fi

echo ""
echo "2. 在后台启动训练..."
echo ""

CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/miniconda3")

# 启动 lr_exp1 在 GPU 0
echo "启动 lr_exp1 在 GPU 0..."
nohup bash -c "
export CUDA_VISIBLE_DEVICES=0
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
cd /root/autodl-tmp/SegFormer-master
python experiment_management/scripts/train_experiment.py lr_exp1
" > /tmp/lr_exp1_background.log 2>&1 &
PID1=$!
echo "  ✅ lr_exp1 PID: $PID1"
echo "  日志: /tmp/lr_exp1_background.log"

sleep 2

# 启动 lr_exp2 在 GPU 1
echo "启动 lr_exp2 在 GPU 1..."
nohup bash -c "
export CUDA_VISIBLE_DEVICES=1
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
cd /root/autodl-tmp/SegFormer-master
python experiment_management/scripts/train_experiment.py lr_exp2
" > /tmp/lr_exp2_background.log 2>&1 &
PID2=$!
echo "  ✅ lr_exp2 PID: $PID2"
echo "  日志: /tmp/lr_exp2_background.log"

echo ""
echo "=========================================="
echo "✅ 训练已在后台启动！"
echo "=========================================="
echo ""
echo "进程信息:"
echo "  lr_exp1: PID $PID1 (GPU 0)"
echo "  lr_exp2: PID $PID2 (GPU 1)"
echo ""
echo "查看日志:"
echo "  tail -f /tmp/lr_exp1_background.log"
echo "  tail -f /tmp/lr_exp2_background.log"
echo ""
echo "查看训练日志:"
echo "  tail -f work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/training.log"
echo "  tail -f work_dirs/ade20k_lr_exp2_lr0.00003_segformer_b1/training.log"
echo ""
echo "检查进程:"
echo "  ps aux | grep train_experiment"
echo ""
echo "停止训练:"
echo "  kill $PID1 $PID2"
echo ""

