#!/bin/bash
# 监控训练进度，训练完成后自动保存结果
# 用法: ./monitor_and_save.sh [interval_seconds]
# 默认每30分钟检查一次

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

INTERVAL=${1:-1800}  # 默认30分钟（1800秒）

echo "=========================================="
echo "训练监控和自动保存"
echo "=========================================="
echo "检查间隔: $INTERVAL 秒 ($(($INTERVAL/60)) 分钟)"
echo "按 Ctrl+C 停止监控"
echo "=========================================="
echo ""

while true; do
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 检查训练状态..."
    
    # 运行自动保存脚本
    ./experiment_management/scripts/auto_save_on_completion.sh lr_exp1 lr_exp2
    
    echo ""
    echo "等待 $INTERVAL 秒后再次检查..."
    echo ""
    sleep $INTERVAL
done

