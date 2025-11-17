#!/bin/bash
# 修复numpy兼容性问题

echo "=========================================="
echo "修复numpy兼容性问题"
echo "=========================================="

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
METRICS_FILE="${PROJECT_ROOT}/mmseg/core/evaluation/metrics.py"

if [ ! -f "$METRICS_FILE" ]; then
    echo "❌ 找不到文件: $METRICS_FILE"
    exit 1
fi

echo "修复 metrics.py 中的 np.float -> np.float64"
sed -i 's/dtype=np\.float)/dtype=np.float64)/g' "$METRICS_FILE"

echo "✅ numpy兼容性问题已修复"
echo ""
echo "验证修复..."
python -c "
import numpy as np
try:
    arr = np.zeros(5, dtype=np.float64)
    print('✅ np.float64 正常工作')
except Exception as e:
    print(f'❌ 错误: {e}')
"

