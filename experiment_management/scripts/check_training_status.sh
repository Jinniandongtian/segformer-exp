#!/bin/bash
# 查看训练状态和进度
# 用法: ./check_training_status.sh

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

echo "=========================================="
echo "训练状态检查"
echo "=========================================="
echo ""

# 检查进程
echo "1. 进程状态:"
TRAIN_PIDS=$(ps aux | grep "train_experiment.py" | grep -v grep | awk '{print $2}')

if [ -z "$TRAIN_PIDS" ]; then
    echo "  ❌ 没有找到训练进程"
else
    for pid in $TRAIN_PIDS; do
        exp=$(ps -p $pid -o args= 2>/dev/null | grep -oP "lr_exp[12]")
        tty=$(ps -p $pid -o tty= 2>/dev/null | tr -d ' ')
        if [ "$tty" = "?" ]; then
            status="✅ 后台运行"
        else
            status="⚠️  关联终端 $tty"
        fi
        echo "  $exp: PID $pid - $status"
    done
fi
echo ""

# 检查GPU使用
echo "2. GPU使用情况:"
nvidia-smi --query-gpu=index,name,utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits | \
    awk -F', ' '{printf "  GPU %s (%s): %s%% 使用, 显存 %s/%s MB\n", $1, $2, $3, $4, $5}'
echo ""

# 检查训练进度
echo "3. 训练进度:"
for exp in "lr_exp1" "lr_exp2"; do
    work_dir=$(python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(data['experiments']['$exp']['work_dir'])
" 2>/dev/null)
    
    if [ -z "$work_dir" ]; then
        echo "  ❌ $exp: 找不到配置"
        continue
    fi
    
    work_dir="work_dirs/$(basename $work_dir)"
    log_file="$work_dir/training.log"
    
    if [ ! -f "$log_file" ]; then
        echo "  ❌ $exp: 训练日志不存在"
        continue
    fi
    
    # 获取最后一行
    last_line=$(tail -1 "$log_file" 2>/dev/null)
    
    if echo "$last_line" | grep -q "Iter"; then
        iter=$(echo "$last_line" | sed -n 's/.*Iter \[\([0-9]*\)\/\([0-9]*\)\].*/\1/p')
        total=$(echo "$last_line" | sed -n 's/.*Iter \[\([0-9]*\)\/\([0-9]*\)\].*/\2/p')
        if [ -n "$iter" ] && [ -n "$total" ]; then
            # 计算进度百分比（使用awk，不依赖bc）
            progress=$(awk "BEGIN {printf \"%.2f\", $iter * 100 / $total}" 2>/dev/null || echo "N/A")
            echo "  📊 $exp: $iter/$total ($progress%)"
            
            # 提取loss和acc（如果有）
            loss=$(echo "$last_line" | grep -oP "loss: [\d.]+" | head -1)
            acc=$(echo "$last_line" | grep -oP "acc: [\d.]+" | head -1)
            if [ -n "$loss" ]; then
                echo "      $loss"
            fi
            if [ -n "$acc" ]; then
                echo "      $acc"
            fi
        else
            echo "  ⚠️  $exp: 无法解析进度"
        fi
    else
        # 尝试提取其他信息
        echo "  ℹ️  $exp: $(echo "$last_line" | cut -c1-80)"
    fi
done
echo ""

# 检查最新检查点
echo "4. 最新检查点:"
for exp in "lr_exp1" "lr_exp2"; do
    work_dir=$(python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(data['experiments']['$exp']['work_dir'])
" 2>/dev/null)
    
    if [ -z "$work_dir" ]; then
        continue
    fi
    
    work_dir="work_dirs/$(basename $work_dir)"
    latest_ckpt=$(ls -t "$work_dir"/iter_*.pth 2>/dev/null | head -1)
    
    if [ -n "$latest_ckpt" ]; then
        iter=$(basename "$latest_ckpt" | sed 's/iter_\([0-9]*\)\.pth/\1/')
        size=$(du -h "$latest_ckpt" 2>/dev/null | cut -f1)
        mtime=$(stat -c %y "$latest_ckpt" 2>/dev/null | cut -d' ' -f1,2 | cut -d'.' -f1)
        echo "  $exp: iter_$iter.pth ($size, 更新于 $mtime)"
    else
        echo "  $exp: 无检查点"
    fi
done
echo ""

echo "=========================================="
echo "查看详细日志:"
echo "  tail -f work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/training.log"
echo "  tail -f work_dirs/ade20k_lr_exp2_lr0.00003_segformer_b1/training.log"
echo ""
echo "查看后台日志:"
echo "  tail -f /tmp/lr_exp1_background.log"
echo "  tail -f /tmp/lr_exp2_background.log"
echo "=========================================="

