#!/bin/bash
# 将正在运行的训练进程移到后台，使其在关闭终端后仍能继续运行
# 用法: ./move_training_to_background.sh

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

echo "=========================================="
echo "将训练进程移到后台"
echo "=========================================="
echo ""

# 查找训练进程
TRAIN_PIDS=$(ps aux | grep "train_experiment.py" | grep -v grep | awk '{print $2}')

if [ -z "$TRAIN_PIDS" ]; then
    echo "❌ 没有找到运行中的训练进程"
    exit 1
fi

echo "找到的训练进程:"
for pid in $TRAIN_PIDS; do
    exp=$(ps -p $pid -o args= | grep -oP "lr_exp[12]")
    echo "  PID: $pid - 实验: $exp"
done
echo ""

echo "⚠️  警告: 这些进程当前关联到终端，关闭终端会停止训练"
echo ""
echo "选项:"
echo "1. 使用 disown 分离进程（推荐，不中断训练）"
echo "2. 使用 screen/tmux 重新启动（需要先停止当前训练）"
echo "3. 使用 nohup 重新启动（需要先停止当前训练）"
echo ""
read -p "请选择 (1/2/3) [默认1]: " choice
choice=${choice:-1}

case $choice in
    1)
        echo ""
        echo "使用 disown 分离进程..."
        for pid in $TRAIN_PIDS; do
            exp=$(ps -p $pid -o args= | grep -oP "lr_exp[12]")
            # 找到进程组的所有进程
            pgid=$(ps -p $pid -o pgid= | tr -d ' ')
            echo "  分离 PID $pid ($exp) 的进程组 $pgid..."
            
            # 使用 disown 分离进程组
            disown -h $pid 2>/dev/null || echo "    ⚠️  无法分离 PID $pid，可能需要使用其他方法"
        done
        echo ""
        echo "✅ 进程已分离（如果成功）"
        echo "⚠️  注意: disown 可能不总是有效，建议使用 screen/tmux 或 nohup"
        ;;
    2)
        echo ""
        echo "使用 screen 重新启动训练..."
        echo "⚠️  这需要先停止当前训练进程"
        read -p "是否停止当前训练进程? (y/N): " stop
        if [ "$stop" = "y" ] || [ "$stop" = "Y" ]; then
            echo "停止训练进程..."
            for pid in $TRAIN_PIDS; do
                kill $pid 2>/dev/null
            done
            sleep 2
            
            echo "使用 screen 启动训练..."
            screen -dmS lr_exp1 bash -c "export CUDA_VISIBLE_DEVICES=0 && source ~/miniconda3/etc/profile.d/conda.sh && conda activate segformer && cd /root/autodl-tmp/SegFormer-master && python experiment_management/scripts/train_experiment.py lr_exp1"
            screen -dmS lr_exp2 bash -c "export CUDA_VISIBLE_DEVICES=1 && source ~/miniconda3/etc/profile.d/conda.sh && conda activate segformer && cd /root/autodl-tmp/SegFormer-master && python experiment_management/scripts/train_experiment.py lr_exp2"
            
            echo "✅ 训练已在 screen 会话中启动"
            echo "查看 screen 会话: screen -ls"
            echo "进入会话: screen -r lr_exp1 或 screen -r lr_exp2"
        else
            echo "取消操作"
        fi
        ;;
    3)
        echo ""
        echo "使用 nohup 重新启动训练..."
        echo "⚠️  这需要先停止当前训练进程"
        read -p "是否停止当前训练进程? (y/N): " stop
        if [ "$stop" = "y" ] || [ "$stop" = "Y" ]; then
            echo "停止训练进程..."
            for pid in $TRAIN_PIDS; do
                kill $pid 2>/dev/null
            done
            sleep 2
            
            echo "使用 nohup 启动训练..."
            nohup bash -c "export CUDA_VISIBLE_DEVICES=0 && source ~/miniconda3/etc/profile.d/conda.sh && conda activate segformer && cd /root/autodl-tmp/SegFormer-master && python experiment_management/scripts/train_experiment.py lr_exp1" > /tmp/lr_exp1_nohup.log 2>&1 &
            PID1=$!
            nohup bash -c "export CUDA_VISIBLE_DEVICES=1 && source ~/miniconda3/etc/profile.d/conda.sh && conda activate segformer && cd /root/autodl-tmp/SegFormer-master && python experiment_management/scripts/train_experiment.py lr_exp2" > /tmp/lr_exp2_nohup.log 2>&1 &
            PID2=$!
            
            echo "✅ 训练已在后台启动"
            echo "  lr_exp1 PID: $PID1, 日志: /tmp/lr_exp1_nohup.log"
            echo "  lr_exp2 PID: $PID2, 日志: /tmp/lr_exp2_nohup.log"
        else
            echo "取消操作"
        fi
        ;;
    *)
        echo "无效选择"
        exit 1
        ;;
esac

