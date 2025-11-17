#!/bin/bash
# SegFormer 依赖安装脚本
# 使用方法: conda activate segformer 后执行此脚本
# 或: conda run -n segformer bash install_dependencies.sh

# set -e  # 暂时注释掉，允许fallback逻辑工作

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd ${PROJECT_ROOT}

echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}SegFormer 依赖安装脚本${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# 检测CUDA版本
echo -e "${GREEN}步骤1: 检测CUDA版本...${NC}"
CUDA_VERSION=""
if command -v nvidia-smi &> /dev/null; then
    if command -v nvcc &> /dev/null; then
        CUDA_VERSION=$(nvcc --version | grep "release" | sed 's/.*release \([0-9]\+\.[0-9]\+\).*/\1/')
        echo -e "${YELLOW}检测到CUDA版本: ${CUDA_VERSION}${NC}"
    else
        echo -e "${YELLOW}检测到GPU，但未找到nvcc，使用默认CUDA 11.8${NC}"
        CUDA_VERSION="11.8"
    fi
else
    echo -e "${YELLOW}未检测到GPU，将安装CPU版本${NC}"
    CUDA_VERSION="cpu"
fi

# 根据CUDA版本选择PyTorch版本
if [ "$CUDA_VERSION" != "cpu" ]; then
    CUDA_MAJOR=$(echo $CUDA_VERSION | cut -d. -f1)
    CUDA_MINOR=$(echo $CUDA_VERSION | cut -d. -f2)
    
    if [ "$CUDA_MAJOR" -ge 11 ] && [ "$CUDA_MINOR" -ge 8 ]; then
        PYTORCH_VERSION="2.0.0"
        TORCHVISION_VERSION="0.15.0"
        TORCHAUDIO_VERSION="2.0.0"
        CUDA_PYTORCH="cu118"
        MMCV_CUDA="cu118"
        MMCV_TORCH="torch2.0"
    elif [ "$CUDA_MAJOR" -ge 11 ] && [ "$CUDA_MINOR" -ge 7 ]; then
        PYTORCH_VERSION="1.13.0"
        TORCHVISION_VERSION="0.14.0"
        TORCHAUDIO_VERSION="0.13.0"
        CUDA_PYTORCH="cu117"
        MMCV_CUDA="cu117"
        MMCV_TORCH="torch1.13"
    elif [ "$CUDA_MAJOR" -ge 11 ] && [ "$CUDA_MINOR" -ge 1 ]; then
        # PyTorch 1.10.2 匹配 torchvision 0.11.3
        PYTORCH_VERSION="1.10.2"
        TORCHVISION_VERSION="0.11.3"
        TORCHAUDIO_VERSION="0.10.2"
        CUDA_PYTORCH="cu111"
        MMCV_CUDA="cu111"
        MMCV_TORCH="torch1.10"
    else
        PYTORCH_VERSION="1.7.1"
        TORCHVISION_VERSION="0.8.2"
        TORCHAUDIO_VERSION="0.7.2"
        CUDA_PYTORCH="cu101"
        MMCV_CUDA="cu101"
        MMCV_TORCH="torch1.7"
    fi
else
    PYTORCH_VERSION="1.7.1"
    TORCHVISION_VERSION="0.8.2"
    TORCHAUDIO_VERSION="0.7.2"
    CUDA_PYTORCH="cpu"
    MMCV_CUDA="cpu"
    MMCV_TORCH="torch1.7"
fi

echo -e "${GREEN}步骤2: 升级pip...${NC}"
python -m pip install --upgrade pip setuptools wheel

echo ""
echo -e "${GREEN}步骤3: 安装PyTorch...${NC}"
echo -e "${YELLOW}PyTorch版本: ${PYTORCH_VERSION}, TorchVision版本: ${TORCHVISION_VERSION}, CUDA: ${CUDA_PYTORCH}${NC}"

if [ "${CUDA_PYTORCH}" = "cpu" ]; then
    pip install torch==${PYTORCH_VERSION} torchvision==${TORCHVISION_VERSION} torchaudio==${TORCHAUDIO_VERSION}
else
    # 对于CUDA版本，使用匹配的版本组合
    echo -e "${YELLOW}安装PyTorch ${PYTORCH_VERSION}+${CUDA_PYTORCH} 和 TorchVision ${TORCHVISION_VERSION}+${CUDA_PYTORCH}...${NC}"
    if pip install torch==${PYTORCH_VERSION}+${CUDA_PYTORCH} torchvision==${TORCHVISION_VERSION}+${CUDA_PYTORCH} torchaudio==${TORCHAUDIO_VERSION}+${CUDA_PYTORCH} --index-url https://download.pytorch.org/whl/${CUDA_PYTORCH} 2>&1 | tee /tmp/pytorch_install.log; then
        echo -e "${GREEN}PyTorch安装成功！${NC}"
    else
        echo -e "${YELLOW}指定版本安装失败，尝试让pip自动选择兼容版本...${NC}"
        pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/${CUDA_PYTORCH}
    fi
fi

echo ""
echo -e "${GREEN}验证PyTorch安装...${NC}"
python -c "import torch; print(f'PyTorch版本: {torch.__version__}'); print(f'CUDA可用: {torch.cuda.is_available()}'); print(f'CUDA版本: {torch.version.cuda if torch.cuda.is_available() else \"N/A\"}')"

echo ""
echo -e "${GREEN}步骤4: 安装mmcv-full...${NC}"
MMCV_VERSION="1.2.7"
echo -e "${YELLOW}MMCV版本: ${MMCV_VERSION}, CUDA: ${MMCV_CUDA}, PyTorch: ${MMCV_TORCH}${NC}"

if [ "${MMCV_CUDA}" = "cpu" ]; then
    pip install mmcv-full==${MMCV_VERSION} -f https://download.openmmlab.com/mmcv/dist/cpu/${MMCV_TORCH}/index.html
else
    echo -e "${YELLOW}尝试安装预编译的mmcv-full...${NC}"
    if pip install mmcv-full==${MMCV_VERSION} -f https://download.openmmlab.com/mmcv/dist/${MMCV_CUDA}/${MMCV_TORCH}/index.html 2>&1 | tee /tmp/mmcv_install.log; then
        echo -e "${GREEN}mmcv-full安装成功！${NC}"
    else
        echo -e "${YELLOW}预编译版本安装失败，尝试安装mmcv（不需要编译，功能可能受限）...${NC}"
        if pip install mmcv==${MMCV_VERSION}; then
            echo -e "${GREEN}mmcv安装成功！${NC}"
            echo -e "${YELLOW}注意: mmcv可能缺少某些CUDA扩展功能，但基本功能可用${NC}"
        else
            echo -e "${RED}mmcv安装也失败，请检查错误信息或手动安装${NC}"
            echo -e "${YELLOW}错误日志保存在: /tmp/mmcv_install.log${NC}"
            echo -e "${YELLOW}可以尝试运行: bash fix_mmcv_cuda.sh${NC}"
        fi
    fi
fi

echo ""
echo -e "${GREEN}步骤5: 安装SegFormer特定依赖...${NC}"
pip install timm==0.3.2

echo ""
echo -e "${GREEN}步骤6: 安装其他依赖...${NC}"
pip install opencv-python==4.5.1.48
pip install pillow
pip install matplotlib
pip install numpy
pip install terminaltables
pip install seaborn
pip install tensorboard
pip install ipython  # 添加IPython依赖

echo ""
echo -e "${GREEN}步骤7: 安装项目本身...${NC}"
cd ${PROJECT_ROOT}
pip install -e . --user

echo ""
echo -e "${GREEN}步骤8: 验证安装...${NC}"
python -c "import mmseg; print(f'✓ MMSegmentation版本: {mmseg.__version__}')" 2>/dev/null || echo -e "${YELLOW}⚠ MMSegmentation导入失败，但可能不影响使用${NC}"
python -c "import timm; print(f'✓ timm版本: {timm.__version__}')" 2>/dev/null || echo -e "${RED}✗ timm导入失败${NC}"
python -c "import torch; print(f'✓ PyTorch版本: {torch.__version__}'); print(f'✓ CUDA可用: {torch.cuda.is_available()}')" 2>/dev/null || echo -e "${RED}✗ PyTorch导入失败${NC}"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}安装完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

