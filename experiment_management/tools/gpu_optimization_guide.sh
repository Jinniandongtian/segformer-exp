#!/bin/bash
# GPU利用率优化指南和使用脚本

echo "=========================================="
echo "GPU利用率优化指南"
echo "=========================================="

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd $PROJECT_ROOT

echo ""
echo "当前GPU状态:"
nvidia-smi --query-gpu=name,memory.total,memory.used,utilization.gpu --format=csv

echo ""
echo "当前训练配置分析:"
echo "  - Batch Size: 2 (太小)"
echo "  - GPU内存使用: ~2.5GB / 24GB (仅10%)"
echo "  - GPU利用率: ~30%"
echo "  - 数据加载时间: 0.004-0.007s (很快)"
echo ""

echo "=========================================="
echo "优化方案"
echo "=========================================="
echo ""
echo "方案1: 修改当前配置文件（适合当前训练）"
echo "  文件: local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py"
echo "  修改: data = dict(samples_per_gpu=8)  # 从2改为8"
echo ""
echo "方案2: 使用优化配置文件（推荐，新训练）"
echo "  文件: local_configs/segformer/B1/segformer.b1.512x512.ade.160k.optimized.py"
echo "  配置: batch_size=8, workers=8, pin_memory=True"
echo ""
echo "方案3: 渐进式优化（安全）"
echo "  1. 先增加到4，测试内存使用"
echo "  2. 再增加到8，测试稳定性"
echo "  3. 最后尝试16（如果内存充足）"
echo ""

echo "=========================================="
echo "预期效果"
echo "=========================================="
echo "  - GPU利用率: 30% -> 60-80%"
echo "  - 训练速度: 提升 3-4倍"
echo "  - 单次迭代时间: 0.15s -> 0.04-0.05s"
echo "  - 总训练时间: 7-8小时 -> 2-3小时"
echo ""

echo "=========================================="
echo "注意事项"
echo "=========================================="
echo "  1. Batch size增加后，需要调整学习率（线性缩放）"
echo "  2. 如果当前训练正在进行，需要先停止再重启"
echo "  3. 建议先用小batch测试，确保不会OOM"
echo "  4. 优化后的配置已包含学习率调整"
echo ""

echo "=========================================="
echo "快速应用优化"
echo "=========================================="
echo ""
echo "如果当前训练可以中断，运行："
echo "  bash apply_gpu_optimization.sh"
echo ""

