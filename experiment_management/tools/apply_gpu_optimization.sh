#!/bin/bash
# 应用GPU优化配置

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd $PROJECT_ROOT

echo "=========================================="
echo "应用GPU优化配置"
echo "=========================================="

# 检查当前训练是否在运行
if pgrep -f "tools/train.py" > /dev/null; then
    echo "⚠️  警告: 检测到训练进程正在运行"
    echo ""
    read -p "是否要停止当前训练并应用优化? (y/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "取消操作"
        exit 1
    fi
    
    echo "正在停止训练进程..."
    pkill -f "tools/train.py"
    sleep 2
fi

# 备份原配置
CONFIG_FILE="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py"
BACKUP_FILE="${CONFIG_FILE}.backup_$(date +%Y%m%d_%H%M%S)"

if [ -f "$CONFIG_FILE" ]; then
    echo "备份原配置文件: $BACKUP_FILE"
    cp "$CONFIG_FILE" "$BACKUP_FILE"
fi

# 应用优化配置
echo ""
echo "应用优化配置..."
echo "  - Batch Size: 2 -> 8"
echo "  - Workers: 4 -> 8"
echo "  - 学习率: 0.00006 -> 0.00024 (线性缩放)"
echo ""

# 使用Python修改配置文件
python << 'PYEOF'
import re

config_file = "local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py"

with open(config_file, 'r') as f:
    content = f.read()

# 修改batch size
content = re.sub(
    r'data = dict\(samples_per_gpu=\d+\)',
    "data = dict(\n    samples_per_gpu=8,\n    workers_per_gpu=8,\n    pin_memory=True,\n    persistent_workers=True,\n)",
    content
)

# 修改学习率（线性缩放：2->8，学习率×4）
content = re.sub(
    r'lr=0\.00006',
    'lr=0.00024',
    content
)

with open(config_file, 'w') as f:
    f.write(content)

print("✅ 配置文件已更新")
PYEOF

echo ""
echo "=========================================="
echo "✅ 优化配置已应用！"
echo "=========================================="
echo ""
echo "修改内容:"
echo "  1. Batch Size: 2 -> 8"
echo "  2. Workers: 4 -> 8"
echo "  3. 学习率: 0.00006 -> 0.00024"
echo "  4. 启用 pin_memory 和 persistent_workers"
echo ""
echo "备份文件: $BACKUP_FILE"
echo ""
echo "现在可以重新开始训练:"
echo "  bash train_single_experiment.sh baseline"
echo ""

