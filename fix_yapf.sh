#!/bin/bash
# 修复yapf版本兼容性问题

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

echo "修复yapf版本兼容性问题..."
echo ""

# 方法1: 修改mmcv的config.py文件，移除verify参数
MMCV_CONFIG="/root/miniconda3/envs/segformer/lib/python3.8/site-packages/mmcv/utils/config.py"

if [ -f "$MMCV_CONFIG" ]; then
    echo "修改mmcv/config.py..."
    # 备份原文件
    cp "$MMCV_CONFIG" "${MMCV_CONFIG}.backup"
    
    # 将verify=True改为verify=False（新版本yapf不再支持verify参数）
    sed -i 's/FormatCode(text, style_config=yapf_style, verify=True)/FormatCode(text, style_config=yapf_style, verify=False)/g' "$MMCV_CONFIG"
    
    echo "✓ 已修改mmcv/config.py"
else
    echo "⚠ 未找到mmcv/config.py文件"
fi

# 验证修复
echo ""
echo "验证修复..."
python << 'EOF'
try:
    from mmcv.utils.config import Config
    cfg = Config(dict(test=1))
    # 测试pretty_text属性
    _ = cfg.pretty_text
    print("✓ Config.pretty_text可用")
    print("✅ yapf兼容性问题已修复！")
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

