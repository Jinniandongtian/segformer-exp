#!/bin/bash
# 快速保存实验结果脚本

echo "=========================================="
echo "SegFormer 实验结果保存工具"
echo "=========================================="

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd $PROJECT_ROOT

# 激活conda环境
source $(conda info --base)/etc/profile.d/conda.sh
conda activate segformer

# 运行保存脚本
echo ""
echo "正在保存所有实验结果..."
echo ""

python scripts/save_experiment_results.py

echo ""
echo "=========================================="
echo "✅ 结果保存完成！"
echo "=========================================="
echo ""
echo "结果保存位置: work_dirs/experiment_results/"
echo ""
echo "查看总摘要:"
echo "  cat work_dirs/experiment_results/all_experiments_summary.txt"
echo ""

