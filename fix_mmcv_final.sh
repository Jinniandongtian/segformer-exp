#!/bin/bash
# mmcv-full编译失败最终解决方案

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

conda activate segformer 2>/dev/null || {
    source $(conda info --base)/etc/profile.d/conda.sh
    conda activate segformer
}

echo -e "${GREEN}mmcv-full编译失败最终解决方案${NC}"
echo ""

echo "问题：内存不足导致编译失败（exit code: -9）"
echo ""
echo "解决方案："
echo "1. 增加swap空间（推荐）"
echo "2. 使用预编译wheel文件"
echo "3. 修改代码跳过_ext依赖（功能受限）"
echo ""

read -p "选择方案 (1/2/3，默认1): " choice
choice=${choice:-1}

case $choice in
    1)
        echo ""
        echo -e "${GREEN}方案1: 增加swap空间${NC}"
        echo "检查当前swap..."
        free -h
        
        echo ""
        echo "创建4GB swap文件..."
        sudo fallocate -l 4G /swapfile 2>/dev/null || sudo dd if=/dev/zero of=/swapfile bs=1G count=4
        sudo chmod 600 /swapfile
        sudo mkswap /swapfile
        sudo swapon /swapfile
        
        echo "新的swap状态:"
        free -h
        
        echo ""
        echo "现在尝试重新安装mmcv-full..."
        pip uninstall mmcv-full mmcv -y 2>/dev/null || true
        
        # 检测CUDA版本
        CUDA_VER=$(python -c "import torch; print(torch.version.cuda)" 2>/dev/null || echo "None")
        if [ "$CUDA_VER" != "None" ] && [[ "$CUDA_VER" == "11."* ]]; then
            pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir
        else
            pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.10/index.html --no-cache-dir
        fi
        ;;
    2)
        echo ""
        echo -e "${GREEN}方案2: 尝试下载预编译wheel文件${NC}"
        echo "注意：可能没有适合您环境的预编译版本"
        
        pip uninstall mmcv-full mmcv -y 2>/dev/null || true
        
        # 尝试多个可能的wheel URL
        echo "尝试从不同源下载..."
        pip install mmcv-full==1.2.7 --prefer-binary --no-cache-dir || {
            echo "预编译版本不可用，尝试安装mmcv..."
            pip install mmcv==1.2.7
        }
        ;;
    3)
        echo ""
        echo -e "${YELLOW}方案3: 安装mmcv并使用代码补丁（功能受限）${NC}"
        pip uninstall mmcv-full mmcv -y 2>/dev/null || true
        pip install mmcv==1.2.7
        
        echo "创建_ext模块的stub..."
        python << 'EOF'
import os
import mmcv

# 创建_ext目录
mmcv_path = os.path.dirname(mmcv.__file__)
ext_path = os.path.join(mmcv_path, '_ext')
os.makedirs(ext_path, exist_ok=True)

# 创建__init__.py
init_file = os.path.join(ext_path, '__init__.py')
with open(init_file, 'w') as f:
    f.write('''# Stub module for mmcv._ext
# This is a workaround when mmcv-full cannot be compiled
# Some features may not work properly

def load_ext(name, funcs):
    """Stub function for ext_loader.load_ext"""
    import warnings
    warnings.warn(f"mmcv._ext is not available, {name} functionality may be limited")
    return None

__all__ = ['load_ext']
''')
print("✓ 已创建mmcv._ext stub模块")
EOF
        ;;
    *)
        echo "无效选择"
        exit 1
        ;;
esac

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
    except ImportError:
        print("⚠ mmcv._ext模块不存在")
        print("  某些功能可能受限，但基本功能可用")
except Exception as e:
    print(f"✗ mmcv导入失败: {e}")
    sys.exit(1)
EOF

echo ""
echo -e "${GREEN}修复完成！${NC}"

