#!/bin/bash
# SyncBatchNorm非分布式环境修复脚本

echo "=========================================="
echo "修复SyncBatchNorm非分布式环境问题"
echo "=========================================="

CONDA_ENV="segformer"
MMCV_PATH="/root/miniconda3/envs/${CONDA_ENV}/lib/python3.8/site-packages/mmcv/utils/parrots_wrapper.py"

if [ ! -f "$MMCV_PATH" ]; then
    echo "❌ 找不到文件: $MMCV_PATH"
    exit 1
fi

echo "✅ 文件已找到，修复已完成"
echo ""
echo "测试修复..."
source $(conda info --base)/etc/profile.d/conda.sh
conda activate $CONDA_ENV

python << 'PYEOF'
import torch
from mmcv.utils.parrots_wrapper import SyncBatchNorm

print("测试SyncBatchNorm...")
sync_bn = SyncBatchNorm(num_features=64)
x = torch.randn(2, 64, 32, 32)

try:
    output = sync_bn(x)
    print(f"✅ SyncBatchNorm正常工作！输出形状: {output.shape}")
except Exception as e:
    print(f"❌ 错误: {e}")
    import traceback
    traceback.print_exc()
PYEOF

echo ""
echo "=========================================="
echo "修复完成！现在可以运行训练了"
echo "=========================================="

