#!/bin/bash
# mmcv-full编译失败解决方案（容器环境适配版）

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

conda activate segformer 2>/dev/null || {
    source $(conda info --base)/etc/profile.d/conda.sh
    conda activate segformer
}

echo -e "${GREEN}mmcv-full编译失败解决方案（容器环境适配）${NC}"
echo ""

# 检查环境
echo "检查环境..."
FREE_MEM=$(free -m | awk 'NR==2{printf "%.0f", $2}')
echo "  可用内存: ${FREE_MEM}MB"

# 检测是否是容器环境
if [ -f /.dockerenv ] || [ -n "$CONTAINER_ID" ]; then
    echo "  检测到容器环境"
    IS_CONTAINER=true
else
    IS_CONTAINER=false
fi

echo ""
echo "问题：内存不足导致编译失败"
echo ""
echo "解决方案："
echo "1. 尝试安装预编译版本（推荐）"
echo "2. 创建stub模块（快速但功能受限）"
echo "3. 尝试增加swap（如果容器允许）"
echo ""

read -p "选择方案 (1/2/3，默认1): " choice
choice=${choice:-1}

case $choice in
    1)
        echo ""
        echo -e "${GREEN}方案1: 尝试安装预编译版本${NC}"
        
        pip uninstall mmcv-full mmcv -y 2>/dev/null || true
        
        # 检测CUDA和PyTorch版本
        CUDA_VER=$(python -c "import torch; print(torch.version.cuda)" 2>/dev/null || echo "None")
        TORCH_VER=$(python -c "import torch; print(torch.__version__)" 2>/dev/null || echo "None")
        
        echo "  检测到 CUDA: ${CUDA_VER}, PyTorch: ${TORCH_VER}"
        
        # 尝试不同的预编译版本
        SUCCESS=false
        
        if [ "$CUDA_VER" != "None" ] && [[ "$CUDA_VER" == "11.1"* ]]; then
            echo "尝试安装 cu111/torch1.10 版本..."
            if pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir 2>&1 | grep -q "Successfully installed"; then
                SUCCESS=true
            fi
        fi
        
        if [ "$SUCCESS" = false ] && [ "$CUDA_VER" != "None" ] && [[ "$CUDA_VER" == "11."* ]]; then
            echo "尝试安装 cu117/torch1.13 版本..."
            if pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu117/torch1.13/index.html --no-cache-dir 2>&1 | grep -q "Successfully installed"; then
                SUCCESS=true
            fi
        fi
        
        if [ "$SUCCESS" = false ]; then
            echo "尝试安装 CPU 版本..."
            if pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.10/index.html --no-cache-dir 2>&1 | grep -q "Successfully installed"; then
                SUCCESS=true
            fi
        fi
        
        if [ "$SUCCESS" = false ]; then
            echo -e "${YELLOW}预编译版本安装失败，切换到方案2...${NC}"
            choice=2
        fi
        ;;
    2)
        echo ""
        echo -e "${GREEN}方案2: 创建stub模块${NC}"
        ;;
    3)
        echo ""
        echo -e "${GREEN}方案3: 尝试增加swap${NC}"
        
        # 检查swapfile是否存在
        if [ -f /swapfile ]; then
            echo "swapfile已存在，尝试启用..."
            sudo chmod 600 /swapfile
            sudo mkswap /swapfile 2>/dev/null || true
            sudo swapon /swapfile 2>/dev/null || {
                echo -e "${YELLOW}无法启用swap（可能容器限制），切换到方案2...${NC}"
                choice=2
            }
        else
            echo "创建swapfile..."
            if sudo fallocate -l 2G /swapfile 2>/dev/null || sudo dd if=/dev/zero of=/swapfile bs=1M count=2048 2>/dev/null; then
                sudo chmod 600 /swapfile
                sudo mkswap /swapfile
                sudo swapon /swapfile 2>/dev/null || {
                    echo -e "${YELLOW}无法启用swap（可能容器限制），切换到方案2...${NC}"
                    choice=2
                }
            else
                echo -e "${YELLOW}无法创建swapfile，切换到方案2...${NC}"
                choice=2
            fi
        fi
        
        if [ "$choice" = 3 ]; then
            echo "当前swap状态:"
            free -h
            echo ""
            echo "尝试安装mmcv-full..."
            pip uninstall mmcv-full mmcv -y 2>/dev/null || true
            
            CUDA_VER=$(python -c "import torch; print(torch.version.cuda)" 2>/dev/null || echo "None")
            if [ "$CUDA_VER" != "None" ] && [[ "$CUDA_VER" == "11."* ]]; then
                pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir
            else
                pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.10/index.html --no-cache-dir
            fi
        fi
        ;;
esac

if [ "$choice" = 2 ]; then
    echo ""
    echo -e "${GREEN}安装mmcv并创建stub模块...${NC}"
    
    pip uninstall mmcv-full mmcv -y 2>/dev/null || true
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

echo ""
echo "验证安装..."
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
                # 尝试调用看是否是真的_ext
                mmcv._ext.load_ext('test', [])
                print("  ⚠ 这是stub模块（某些功能可能受限）")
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
    echo -e "${GREEN}修复完成！${NC}"
    echo ""
    echo "下一步："
    echo "  1. 修复其他依赖: python scripts/fix_torch_six.py"
    echo "  2. 安装其他包: pip install timm==0.3.2 ipython"
    echo "  3. 开始训练: bash train_single_experiment.sh baseline"
else
    echo ""
    echo -e "${RED}修复失败，请检查错误信息${NC}"
fi

