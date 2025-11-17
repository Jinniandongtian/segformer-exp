#!/bin/bash
# 快速修复IPython缺失问题

conda activate segformer 2>/dev/null || {
    source $(conda info --base)/etc/profile.d/conda.sh
    conda activate segformer
}

echo "安装IPython..."
pip install ipython

echo ""
echo "验证安装..."
python -c "from IPython import embed; print('✓ IPython安装成功')" && echo "✓ IPython可以正常导入" || echo "✗ IPython导入失败"

echo ""
echo "修复完成！"


