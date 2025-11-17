#!/bin/bash
# 监控ablation_exp2训练进度

WORK_DIR="/root/autodl-tmp/SegFormer-master/work_dirs/coco2017_ablation_exp2_lr0.00006_embed256_drop0.0_segformer_b1"

echo "=========================================="
echo "监控 ablation_exp2 训练进度"
echo "=========================================="
echo ""

while true; do
    clear
    echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
    echo ""
    
    # 检查训练进程
    if ps aux | grep -E "train.py.*ablation_exp2" | grep -v grep > /dev/null; then
        echo "✓ 训练进程正在运行"
    else
        echo "⚠ 训练进程未运行"
    fi
    
    echo ""
    echo "最新检查点:"
    ls -lht "$WORK_DIR"/iter_*.pth 2>/dev/null | head -1 | awk '{print "  " $9 " (" $5 ")"}'
    
    echo ""
    echo "训练日志最后几行:"
    tail -3 "$WORK_DIR/training.log" 2>/dev/null | sed 's/^/  /'
    
    echo ""
    echo "按 Ctrl+C 退出监控"
    sleep 10
done


