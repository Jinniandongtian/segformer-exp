#!/bin/bash
# 停止lr_exp1的单GPU训练，重新启动为2个GPU训练
# 用法: ./restart_lr_exp1_2gpu.sh

# 切换到项目根目录
cd /root/autodl-tmp/SegFormer-master || {
    echo "❌ 错误: 无法切换到项目目录"
    exit 1
}

echo "=========================================="
echo "重启lr_exp1为2个GPU训练"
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

# 1. 停止当前lr_exp1训练
echo "1. 停止当前lr_exp1训练..."
TRAIN_PIDS=$(ps aux | grep "train.py.*lr_exp1\|train_experiment.py.*lr_exp1" | grep -v grep | awk '{print $2}')

if [ -n "$TRAIN_PIDS" ]; then
    echo "找到以下训练进程:"
    for pid in $TRAIN_PIDS; do
        echo "  PID: $pid"
    done
    echo "正在停止..."
    for pid in $TRAIN_PIDS; do
        kill $pid 2>/dev/null
    done
    sleep 3
    
    # 检查是否还有残留进程
    REMAINING=$(ps aux | grep "train.py.*lr_exp1" | grep -v grep | wc -l)
    if [ "$REMAINING" -gt 0 ]; then
        echo "⚠️  仍有 $REMAINING 个训练进程在运行，强制停止..."
        pkill -f "train.py.*lr_exp1"
        sleep 2
    fi
    echo "✅ 训练已停止"
else
    echo "ℹ️  没有找到运行中的lr_exp1训练进程"
fi

echo ""

# 2. 检查最新检查点
work_dir="work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1"

latest_ckpt=$(ls -t "$work_dir"/iter_*.pth 2>/dev/null | head -1)

if [ -z "$latest_ckpt" ]; then
    echo "❌ 错误: 找不到检查点文件"
    echo "检查目录: $work_dir"
    ls -la "$work_dir"/iter_*.pth 2>/dev/null | head -3
    exit 1
fi

iter_num=$(basename "$latest_ckpt" | sed 's/iter_\([0-9]*\)\.pth/\1/')
echo "✅ 找到检查点: iter_$iter_num.pth"
echo "   完整路径: $latest_ckpt"
echo ""

# 3. 启动2个GPU训练
echo "2. 启动2个GPU分布式训练..."
echo ""

CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/miniconda3")
CONFIG_FILE="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_exp1.py"

# 使用分布式训练
echo "使用分布式训练（2个GPU）..."
echo "配置文件: $CONFIG_FILE"
echo "工作目录: $work_dir"
echo "恢复检查点: $latest_ckpt"
echo ""

nohup bash -c "
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate segformer
cd /root/autodl-tmp/SegFormer-master
./tools/dist_train.sh $CONFIG_FILE 2 \
    --work-dir $work_dir \
    --resume-from $latest_ckpt
" > /tmp/lr_exp1_2gpu.log 2>&1 &
PID=$!

echo "✅ 训练已在后台启动"
echo "  PID: $PID"
echo "  日志: /tmp/lr_exp1_2gpu.log"
echo "  训练日志: $work_dir/training.log"
echo ""

echo "=========================================="
echo "✅ lr_exp1已重启为2个GPU训练"
echo "=========================================="
echo ""
echo "查看训练状态:"
echo "  ps aux | grep dist_train"
echo ""
echo "查看GPU使用:"
echo "  watch -n 1 nvidia-smi"
echo ""
echo "查看训练日志:"
echo "  tail -f $work_dir/training.log"
echo ""

