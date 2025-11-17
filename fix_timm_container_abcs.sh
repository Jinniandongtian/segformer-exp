#!/bin/bash
# 修复timm container_abcs兼容性问题

# 初始化conda
if [ -z "$CONDA_DEFAULT_ENV" ] || [ "$CONDA_DEFAULT_ENV" != "segformer" ]; then
    if [ -f "$(conda info --base)/etc/profile.d/conda.sh" ]; then
        source $(conda info --base)/etc/profile.d/conda.sh
    fi
    conda activate segformer 2>/dev/null || {
        echo "警告: 无法激活conda环境，尝试直接使用python"
        export PATH="/root/miniconda3/envs/segformer/bin:$PATH"
    }
fi

echo "修复timm container_abcs兼容性问题..."
echo ""

TIMM_HELPERS="/root/miniconda3/envs/segformer/lib/python3.8/site-packages/timm/models/layers/helpers.py"

if [ -f "$TIMM_HELPERS" ]; then
    echo "检查timm/helpers.py..."
    
    # 检查是否已经修复
    if grep -q "isinstance(container_abcs, tuple)" "$TIMM_HELPERS"; then
        echo "✓ 已经修复过了"
    else
        echo "备份原文件..."
        cp "$TIMM_HELPERS" "${TIMM_HELPERS}.backup"
        
        echo "修复helpers.py..."
        python << 'EOF'
import re

file_path = "/root/miniconda3/envs/segformer/lib/python3.8/site-packages/timm/models/layers/helpers.py"

with open(file_path, 'r') as f:
    content = f.read()

# 替换导入部分
old_import = """from itertools import repeat
from torch._six import container_abcs


# From PyTorch internals"""

new_import = """from itertools import repeat
try:
    from torch._six import container_abcs
    # Fix for PyTorch 1.10+ where container_abcs is a tuple
    if isinstance(container_abcs, tuple):
        # Extract classes from tuple
        Iterable, Mapping, Sequence = container_abcs
        container_abcs = type('container_abcs', (), {'Iterable': Iterable, 'Mapping': Mapping, 'Sequence': Sequence})()
except (ImportError, AttributeError):
    # Fallback if torch._six doesn't exist or container_abcs is not available
    try:
        from collections.abc import Iterable, Mapping, Sequence
    except ImportError:
        from collections import Iterable, Mapping, Sequence
    container_abcs = type('container_abcs', (), {'Iterable': Iterable, 'Mapping': Mapping, 'Sequence': Sequence})()


# From PyTorch internals"""

content = content.replace(old_import, new_import)

with open(file_path, 'w') as f:
    f.write(content)

print("✓ 已修复timm/helpers.py")
EOF
        
        echo "✓ 修复完成"
    fi
else
    echo "⚠ 未找到timm/helpers.py文件"
    exit 1
fi

# 验证修复
echo ""
echo "验证修复..."
python << 'EOF'
try:
    from timm.models.layers.helpers import to_2tuple
    result = to_2tuple(512)
    assert result == (512, 512), f"Expected (512, 512), got {result}"
    print("✓ to_2tuple可用")
    
    from mmseg.models.backbones.mix_transformer import mit_b1
    print("✓ mit_b1导入成功")
    print("✅ timm兼容性问题已修复！")
except Exception as e:
    print(f"✗ 修复失败: {e}")
    import traceback
    traceback.print_exc()
    exit(1)
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 修复完成！现在可以正常训练了"
else
    echo ""
    echo "❌ 修复失败，请检查错误信息"
    exit 1
fi

