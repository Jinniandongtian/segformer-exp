#!/bin/bash
# 快速修复conda初始化问题
# 使用方法: bash fix_conda.sh

echo "正在修复conda初始化问题..."

# 初始化conda
conda init bash

# 获取conda base路径
CONDA_BASE=$(conda info --base)

# 创建conda.sh的source命令
echo ""
echo "=========================================="
echo "请执行以下命令来修复conda激活问题:"
echo "=========================================="
echo ""
echo "source ${CONDA_BASE}/etc/profile.d/conda.sh"
echo "conda activate segformer"
echo ""
echo "或者将以下行添加到 ~/.bashrc 文件中:"
echo "source ${CONDA_BASE}/etc/profile.d/conda.sh"
echo ""
echo "然后执行: source ~/.bashrc"

