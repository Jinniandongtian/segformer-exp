#!/bin/bash
# 快速修复脚本：解决mmcv和timm安装问题

# 移除set -e以允许错误处理

conda activate segformer 2>/dev/null || {
    source $(conda info --base)/etc/profile.d/conda.sh
    conda activate segformer
}

echo "步骤1: 卸载失败的包..."
pip uninstall mmcv-full mmcv timm -y 2>/dev/null || true

echo ""
echo "步骤2: 安装mmcv（不需要编译）..."
pip install mmcv==1.2.7 || pip install mmcv

echo ""
echo "步骤3: 修复timm兼容性..."
# 修复torch._six兼容性
python << 'EOF'
import os
import torch

try:
    torch_path = os.path.dirname(torch.__file__)
    six_file = os.path.join(torch_path, '_six.py')
    
    if os.path.exists(six_file):
        with open(six_file, 'r') as f:
            content = f.read()
        
        if 'container_abcs' not in content:
            fix_code = '''
try:
    from collections.abc import Iterable, Mapping, Sequence
except ImportError:
    from collections import Iterable, Mapping, Sequence

container_abcs = (Iterable, Mapping, Sequence)
'''
            with open(six_file, 'a') as f:
                f.write(fix_code)
            print("✓ 已修复torch._six兼容性")
        else:
            print("✓ torch._six已包含container_abcs")
    else:
        print("未找到torch._six.py")
except Exception as e:
    print(f"修复失败: {e}")
EOF

echo ""
echo "步骤4: 安装timm..."
pip install timm==0.3.2 || pip install "timm>=0.4.0"

echo ""
echo "步骤6: 安装其他依赖..."
pip install ipython 2>/dev/null || echo "IPython安装失败或已存在"
python << 'EOF'
try:
    import mmcv
    print(f"✓ mmcv: {mmcv.__version__}")
except Exception as e:
    print(f"✗ mmcv: {e}")

try:
    import timm
    print(f"✓ timm: {timm.__version__}")
except Exception as e:
    print(f"✗ timm: {e}")

try:
    import mmseg
    print(f"✓ mmseg: {mmseg.__version__}")
except Exception as e:
    print(f"✗ mmseg: {e}")
EOF

echo ""
echo "修复完成！"

