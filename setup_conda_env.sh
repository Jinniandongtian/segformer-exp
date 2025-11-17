#!/bin/bash
# SegFormer Conda环境安装脚本（兼容版本）
# 参考: https://github.com/NVlabs/SegFormer
# 功能：自动创建conda环境并安装所有依赖

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 项目根目录
PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd ${PROJECT_ROOT}

echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}SegFormer Conda环境安装脚本${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# 环境名称
ENV_NAME="segformer"
PYTHON_VERSION="3.8"

# 检查conda是否安装
if ! command -v conda &> /dev/null; then
    echo -e "${RED}错误: conda未安装，请先安装Anaconda或Miniconda${NC}"
    exit 1
fi

echo -e "${GREEN}步骤1: 检查CUDA版本...${NC}"
# 检查CUDA版本
CUDA_VERSION=""
if command -v nvidia-smi &> /dev/null; then
    CUDA_SMI=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1)
    if command -v nvcc &> /dev/null; then
        CUDA_VERSION=$(nvcc --version | grep "release" | sed 's/.*release \([0-9]\+\.[0-9]\+\).*/\1/')
        echo -e "${YELLOW}检测到CUDA版本: ${CUDA_VERSION}${NC}"
    else
        echo -e "${YELLOW}检测到GPU，但未找到nvcc，将使用默认CUDA版本${NC}"
        CUDA_VERSION="11.8"
    fi
else
    echo -e "${YELLOW}未检测到GPU，将安装CPU版本的PyTorch${NC}"
    CUDA_VERSION="cpu"
fi

# 确定PyTorch和mmcv版本
if [ "$CUDA_VERSION" != "cpu" ]; then
    # 根据CUDA版本选择PyTorch版本
    CUDA_MAJOR=$(echo $CUDA_VERSION | cut -d. -f1)
    CUDA_MINOR=$(echo $CUDA_VERSION | cut -d. -f2)
    
    if [ "$CUDA_MAJOR" -ge 11 ] && [ "$CUDA_MINOR" -ge 8 ]; then
        PYTORCH_VERSION="2.0.0"
        CUDA_PYTORCH="cu118"
        MMCV_CUDA="cu118"
        MMCV_TORCH="torch2.0"
    elif [ "$CUDA_MAJOR" -ge 11 ] && [ "$CUDA_MINOR" -ge 7 ]; then
        PYTORCH_VERSION="1.13.0"
        CUDA_PYTORCH="cu117"
        MMCV_CUDA="cu117"
        MMCV_TORCH="torch1.13"
    elif [ "$CUDA_MAJOR" -ge 11 ] && [ "$CUDA_MINOR" -ge 1 ]; then
        PYTORCH_VERSION="1.10.0"
        CUDA_PYTORCH="cu111"
        MMCV_CUDA="cu111"
        MMCV_TORCH="torch1.10"
    else
        PYTORCH_VERSION="1.7.1"
        CUDA_PYTORCH="cu101"
        MMCV_CUDA="cu101"
        MMCV_TORCH="torch1.7"
    fi
else
    PYTORCH_VERSION="1.7.1"
    CUDA_PYTORCH="cpu"
    MMCV_CUDA="cpu"
    MMCV_TORCH="torch1.7"
fi

echo -e "${GREEN}步骤2: 创建conda环境...${NC}"
# 检查环境是否已存在
if conda env list | grep -q "^${ENV_NAME} "; then
    echo -e "${YELLOW}环境 ${ENV_NAME} 已存在${NC}"
    read -p "是否删除并重新创建? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}删除现有环境...${NC}"
        conda env remove -n ${ENV_NAME} -y
    else
        echo -e "${YELLOW}使用现有环境，跳过创建步骤${NC}"
        SKIP_CREATE=1
    fi
fi

if [ -z "$SKIP_CREATE" ]; then
    echo -e "${GREEN}创建conda环境: ${ENV_NAME} (Python ${PYTHON_VERSION})${NC}"
    conda create -n ${ENV_NAME} python=${PYTHON_VERSION} -y
fi

echo -e "${GREEN}步骤3: 激活环境并安装依赖...${NC}"
echo -e "${YELLOW}请手动执行以下命令安装依赖:${NC}"
echo ""
echo -e "${BLUE}conda activate ${ENV_NAME}${NC}"
echo -e "${BLUE}bash install_dependencies.sh${NC}"
echo ""
echo -e "${YELLOW}或者使用更简单的方式:${NC}"
echo -e "${BLUE}conda activate ${ENV_NAME} && bash install_dependencies.sh${NC}"
echo ""

# 尝试自动安装（如果conda版本支持）
if command -v conda &> /dev/null; then
    echo -e "${YELLOW}尝试自动安装（如果失败请手动执行上述命令）...${NC}"
    echo ""
    
    # 初始化conda
    CONDA_BASE=$(conda info --base)
    if [ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]; then
        source ${CONDA_BASE}/etc/profile.d/conda.sh
    else
        # 如果conda.sh不存在，尝试初始化conda
        echo -e "${YELLOW}初始化conda...${NC}"
        conda init bash 2>/dev/null || echo -e "${YELLOW}conda init失败，将使用source方式${NC}"
        if [ -f "${CONDA_BASE}/etc/profile.d/conda.sh" ]; then
            source ${CONDA_BASE}/etc/profile.d/conda.sh
        fi
    fi
    
    # 激活环境并安装
    if conda activate ${ENV_NAME} 2>/dev/null; then
        bash install_dependencies.sh
        echo ""
        echo -e "${GREEN}========================================${NC}"
        echo -e "${GREEN}安装完成！${NC}"
        echo -e "${GREEN}========================================${NC}"
    else
        echo -e "${YELLOW}无法自动激活环境${NC}"
        echo -e "${YELLOW}请执行以下命令手动安装:${NC}"
        echo -e "${BLUE}source \$(conda info --base)/etc/profile.d/conda.sh${NC}"
        echo -e "${BLUE}conda activate ${ENV_NAME}${NC}"
        echo -e "${BLUE}bash install_dependencies.sh${NC}"
    fi
else
    echo -e "${YELLOW}请按照上述提示手动安装${NC}"
fi

echo ""
echo -e "${YELLOW}使用以下命令激活环境:${NC}"
echo -e "${BLUE}conda activate ${ENV_NAME}${NC}"
echo ""
