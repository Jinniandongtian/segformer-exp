#!/bin/bash
# 修复mmcv._ext缺失问题

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

conda activate segformer 2>/dev/null || {
    source $(conda info --base)/etc/profile.d/conda.sh
    conda activate segformer
}

echo -e "${GREEN}修复mmcv._ext缺失问题...${NC}"
echo ""

# 检查当前安装的mmcv版本
echo "步骤1: 检查当前mmcv安装..."
python -c "import mmcv; print(f'当前mmcv版本: {mmcv.__version__}'); print(f'mmcv路径: {mmcv.__file__}')" 2>/dev/null || echo "mmcv未安装"

echo ""
echo "步骤2: 卸载当前的mmcv..."
pip uninstall mmcv-full mmcv -y 2>/dev/null || true

echo ""
echo "步骤3: 尝试安装预编译的mmcv-full..."

# 检测PyTorch和CUDA版本
PYTORCH_VERSION=$(python -c "import torch; v=torch.__version__; print('.'.join(v.split('.')[:2]))" 2>/dev/null || echo "1.10")
CUDA_VERSION=$(python -c "import torch; print(torch.version.cuda)" 2>/dev/null || echo "None")

echo "检测到 PyTorch版本: ${PYTORCH_VERSION}, CUDA版本: ${CUDA_VERSION}"

# 根据CUDA版本尝试安装
if [ "$CUDA_VERSION" != "None" ] && [ -n "$CUDA_VERSION" ]; then
    if [[ "$CUDA_VERSION" == "11."* ]]; then
        echo "尝试安装CUDA 11.1版本的mmcv-full..."
        pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir || {
            echo -e "${YELLOW}CUDA版本安装失败，尝试CPU版本...${NC}"
            pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.10/index.html --no-cache-dir
        }
    else
        echo "尝试安装CPU版本的mmcv-full..."
        pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.10/index.html --no-cache-dir
    fi
else
    echo "未检测到CUDA，安装CPU版本..."
    pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.10/index.html --no-cache-dir
fi

echo ""
echo "步骤4: 验证安装..."
python << 'EOF'
import sys
try:
    import mmcv
    print(f"✓ mmcv版本: {mmcv.__version__}")
    
    # 尝试导入_ext模块
    try:
        import mmcv._ext
        print("✓ mmcv._ext模块存在")
        print("✓ mmcv-full安装成功！")
    except ImportError:
        print("✗ mmcv._ext模块不存在")
        print("  mmcv-full可能未正确安装")
        print("  建议: 尝试安装预编译版本或增加swap空间后重新编译")
        sys.exit(1)
        
except Exception as e:
    print(f"✗ mmcv导入失败: {e}")
    sys.exit(1)
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}修复完成！可以开始训练了！${NC}"
else
    echo ""
    echo -e "${YELLOW}如果仍然失败，请尝试增加swap空间后重新编译${NC}"
fi

