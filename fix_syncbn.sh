#!/bin/bash
# 修复SyncBN _specify_ddp_gpu_num问题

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

echo "修复SyncBN _specify_ddp_gpu_num问题..."
echo ""

PARROTS_WRAPPER="/root/miniconda3/envs/segformer/lib/python3.8/site-packages/mmcv/utils/parrots_wrapper.py"

if [ -f "$PARROTS_WRAPPER" ]; then
    echo "检查parrots_wrapper.py..."
    
    # 检查是否已经修复
    if grep -q "hasattr(super(), '_specify_ddp_gpu_num')" "$PARROTS_WRAPPER"; then
        echo "✓ 已经修复过了"
    else
        echo "备份原文件..."
        cp "$PARROTS_WRAPPER" "${PARROTS_WRAPPER}.backup"
        
        echo "修复parrots_wrapper.py..."
        python << 'EOF'
import re

file_path = "/root/miniconda3/envs/segformer/lib/python3.8/site-packages/mmcv/utils/parrots_wrapper.py"

with open(file_path, 'r') as f:
    content = f.read()

# 替换_specify_ddp_gpu_num方法
old_method = """    def _specify_ddp_gpu_num(self, gpu_size):
        if TORCH_VERSION != 'parrots':
            super()._specify_ddp_gpu_num(gpu_size)"""

new_method = """    def _specify_ddp_gpu_num(self, gpu_size):
        if TORCH_VERSION != 'parrots':
            # Check if the method exists in parent class
            if hasattr(super(), '_specify_ddp_gpu_num'):
                super()._specify_ddp_gpu_num(gpu_size)
            # If not available, it's likely single GPU or CPU mode, skip it"""

content = content.replace(old_method, new_method)

with open(file_path, 'w') as f:
    f.write(content)

print("✓ 已修复parrots_wrapper.py")
EOF
        
        echo "✓ 修复完成"
    fi
else
    echo "⚠ 未找到parrots_wrapper.py文件"
    exit 1
fi

# 验证修复
echo ""
echo "验证修复..."
python << 'EOF'
try:
    from mmcv.cnn.bricks import build_norm_layer
    
    # 测试SyncBN创建
    name, layer = build_norm_layer(dict(type='SyncBN', requires_grad=True), 64)
    print(f"✓ SyncBN创建成功: {name}, {type(layer).__name__}")
    
    # 测试SegFormerHead导入
    from mmseg.models.decode_heads.segformer_head import SegFormerHead
    print("✓ SegFormerHead导入成功")
    
    print("✅ SyncBN兼容性问题已修复！")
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


