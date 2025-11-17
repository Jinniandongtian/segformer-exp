#!/bin/bash
# 监控训练进度

cd /root/autodl-tmp/SegFormer-master

WORK_DIR="work_dirs/ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1"

if [ ! -f "${WORK_DIR}/training.log" ]; then
    echo "❌ 找不到训练日志: ${WORK_DIR}/training.log"
    exit 1
fi

echo "=========================================="
echo "训练监控"
echo "=========================================="
echo ""

# 检查训练进程
if pgrep -f "tools/train.py" > /dev/null; then
    echo "✅ 训练进程正在运行"
else
    echo "⚠️  未检测到训练进程"
fi

echo ""

# 显示最新日志
echo "最新训练日志 (最后10行):"
echo "----------------------------------------"
tail -10 "${WORK_DIR}/training.log" | grep -E "Iter|INFO|ERROR|WARNING" | tail -10

echo ""
echo "----------------------------------------"

# 显示训练进度
LATEST_ITER=$(tail -100 "${WORK_DIR}/training.log" | grep "Iter \[" | tail -1 | sed -n 's/.*Iter \[\([0-9]*\)\/.*/\1/p')
if [ -n "$LATEST_ITER" ]; then
    PROGRESS=$(echo "scale=2; $LATEST_ITER * 100 / 160000" | bc)
    echo "当前进度: Iter $LATEST_ITER / 160000 (${PROGRESS}%)"
    
    # 提取最新指标
    tail -100 "${WORK_DIR}/training.log" | grep "Iter \[$LATEST_ITER" | tail -1 | grep -oE "loss: [0-9.]+|acc_seg: [0-9.]+|time: [0-9.]+" | head -3
fi

echo ""
echo "实时监控命令:"
echo "  tail -f ${WORK_DIR}/training.log"
echo ""

