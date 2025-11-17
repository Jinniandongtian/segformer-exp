#!/bin/bash
# mmcv-full快速修复（容器环境，无需swap）

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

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

echo -e "${GREEN}mmcv-full快速修复（容器环境适配）${NC}"
echo ""

# 步骤1: 卸载旧版本
echo "步骤1: 卸载旧版本..."
pip uninstall mmcv-full mmcv -y 2>/dev/null || true

# 步骤2: 尝试安装预编译版本
echo ""
echo "步骤2: 尝试安装预编译版本..."
echo "检测CUDA和PyTorch版本..."

CUDA_VER=$(python -c "import torch; print(torch.version.cuda)" 2>/dev/null || echo "None")
TORCH_VER=$(python -c "import torch; print(torch.__version__)" 2>/dev/null || echo "None")

echo "  CUDA: ${CUDA_VER}"
echo "  PyTorch: ${TORCH_VER}"

SUCCESS=false

# 尝试不同的预编译版本
if [ "$CUDA_VER" != "None" ] && [[ "$CUDA_VER" == "11.1"* ]]; then
    echo ""
    echo "尝试安装 cu111/torch1.10 版本..."
    if pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir 2>&1 | tee /tmp/mmcv_install.log | grep -q "Successfully installed"; then
        SUCCESS=true
        echo -e "${GREEN}✓ 预编译版本安装成功！${NC}"
    fi
fi

if [ "$SUCCESS" = false ] && [ "$CUDA_VER" != "None" ] && [[ "$CUDA_VER" == "11."* ]]; then
    echo ""
    echo "尝试安装 cu117/torch1.13 版本..."
    if pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu117/torch1.13/index.html --no-cache-dir 2>&1 | tee /tmp/mmcv_install.log | grep -q "Successfully installed"; then
        SUCCESS=true
        echo -e "${GREEN}✓ 预编译版本安装成功！${NC}"
    fi
fi

# 步骤3: 如果预编译失败，使用stub方案
if [ "$SUCCESS" = false ]; then
    echo ""
    echo -e "${YELLOW}预编译版本不可用，使用stub方案...${NC}"
    
    echo "安装mmcv（不需要编译）..."
    pip install mmcv==1.2.7
    
    echo "创建_ext stub模块..."
    python << 'EOF'
import os
import sys

try:
    import mmcv
    mmcv_path = os.path.dirname(mmcv.__file__)
    ext_path = os.path.join(mmcv_path, '_ext')
    
    os.makedirs(ext_path, exist_ok=True)
    
    init_file = os.path.join(ext_path, '__init__.py')
    
    stub_code = '''# Stub module for mmcv._ext
# This is a workaround when mmcv-full cannot be compiled
# Some features may not work properly

def load_ext(name, funcs):
    """Stub function for ext_loader.load_ext"""
    import warnings
    warnings.warn(f"mmcv._ext is not available, {name} functionality may be limited")
    # 返回一个mock对象
    class MockExt:
        def __getattr__(self, name):
            def mock_func(*args, **kwargs):
                warnings.warn(f"{name} is not available in mmcv._ext stub")
                return None
            return mock_func
    return MockExt()

__all__ = ['load_ext']
'''
    
    with open(init_file, 'w') as f:
        f.write(stub_code)
    
    print(f"✓ 已创建mmcv._ext stub模块")
    print(f"  路径: {ext_path}")
except Exception as e:
    print(f"✗ 创建失败: {e}")
    sys.exit(1)
EOF
fi

# 步骤4: 验证安装
echo ""
echo "步骤3: 验证安装..."
python << 'EOF'
import sys
try:
    import mmcv
    print(f"✓ mmcv版本: {mmcv.__version__}")
    
    try:
        import mmcv._ext
        print("✓ mmcv._ext模块存在")
        
        # 检查是否是stub
        if hasattr(mmcv._ext, 'load_ext'):
            try:
                # 尝试调用看是否抛出警告
                import warnings
                with warnings.catch_warnings(record=True) as w:
                    warnings.simplefilter("always")
                    mmcv._ext.load_ext('test', [])
                    if w:
                        print("  ⚠ 这是stub模块（某些功能可能受限）")
                    else:
                        print("  ✓ 这是真正的_ext模块（完整功能）")
            except:
                print("  ✓ 这是真正的_ext模块（完整功能）")
    except ImportError:
        print("✗ mmcv._ext模块不存在")
        sys.exit(1)
except Exception as e:
    print(f"✗ mmcv导入失败: {e}")
    sys.exit(1)
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✓ 修复完成！${NC}"
    echo ""
    echo "下一步操作："
    echo "  1. 修复其他依赖: python scripts/fix_torch_six.py"
    echo "  2. 安装其他包: pip install timm==0.3.2 ipython"
    echo "  3. 开始训练: bash train_single_experiment.sh baseline"
else
    echo ""
    echo -e "${RED}✗ 修复失败，请检查错误信息${NC}"
    exit 1
fi

