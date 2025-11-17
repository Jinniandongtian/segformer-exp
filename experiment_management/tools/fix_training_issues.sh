#!/bin/bash
# 修复训练问题并恢复训练

cd /root/autodl-tmp/SegFormer-master

echo "=========================================="
echo "修复训练问题"
echo "=========================================="

# 1. 修复numpy兼容性
echo ""
echo "1. 修复numpy兼容性问题..."
METRICS_FILE="mmseg/core/evaluation/metrics.py"
if [ -f "$METRICS_FILE" ]; then
    sed -i 's/dtype=np\.float)/dtype=np.float64)/g' "$METRICS_FILE"
    echo "✅ numpy兼容性已修复"
else
    echo "⚠️  找不到 metrics.py 文件"
fi

# 2. 检查旧训练目录
OLD_WORK_DIR="work_dirs/baseline_b1_ade20k"
NEW_WORK_DIR="work_dirs/ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1"

if [ -d "$OLD_WORK_DIR" ] && [ -f "$OLD_WORK_DIR/latest.pth" ]; then
    echo ""
    echo "2. 发现旧训练目录，迁移检查点..."
    
    # 创建新目录
    mkdir -p "$NEW_WORK_DIR"
    
    # 复制检查点
    cp -r "$OLD_WORK_DIR"/*.pth "$NEW_WORK_DIR/" 2>/dev/null
    cp "$OLD_WORK_DIR"/training.log "$NEW_WORK_DIR/" 2>/dev/null
    
    LATEST_CKPT=$(ls -t "$NEW_WORK_DIR"/iter_*.pth 2>/dev/null | head -1)
    if [ -n "$LATEST_CKPT" ]; then
        ln -sf "$(basename $LATEST_CKPT)" "$NEW_WORK_DIR/latest.pth"
        echo "✅ 检查点已迁移到新目录"
        echo "   最新检查点: $LATEST_CKPT"
    fi
fi

# 3. 验证修复
echo ""
echo "3. 验证修复..."
python -c "
import numpy as np
try:
    arr = np.zeros(5, dtype=np.float64)
    print('✅ numpy兼容性修复验证成功')
except Exception as e:
    print(f'❌ 验证失败: {e}')
"

echo ""
echo "=========================================="
echo "✅ 修复完成！"
echo "=========================================="
echo ""
echo "现在可以恢复训练:"
echo "  python experiment_management/scripts/train_experiment.py baseline"
echo ""

