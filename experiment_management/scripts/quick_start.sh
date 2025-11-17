#!/bin/bash
# SegFormer ADE20K 实验快速启动脚本

cd /root/autodl-tmp/SegFormer-master

echo "=========================================="
echo "SegFormer ADE20K 实验系统"
echo "=========================================="
echo ""
echo "可用操作:"
echo "  1. 训练单个实验"
echo "  2. 评估单个实验"
echo "  3. 运行所有实验（训练+评估）"
echo "  4. 只训练所有实验"
echo "  5. 只评估所有实验"
echo "  6. 保存所有实验结果"
echo "  7. 查看实验列表"
echo ""
read -p "请选择操作 (1-7): " choice

case $choice in
    1)
        echo ""
        echo "可用实验:"
        echo "  - baseline: 基准模型"
        echo "  - lr_exp1: 学习率实验1 (lr=0.0001)"
        echo "  - lr_exp2: 学习率实验2 (lr=0.00003)"
        echo "  - decoder_embed_exp1: Decoder维度实验1 (dim=128)"
        echo "  - decoder_embed_exp2: Decoder维度实验2 (dim=512)"
        echo "  - dropout_exp1: Dropout实验1 (drop=0.2)"
        echo "  - dropout_exp2: Dropout实验2 (drop=0.05)"
        echo ""
        read -p "请输入实验名称: " exp_name
        python experiment_management/scripts/train_experiment.py $exp_name
        ;;
    2)
        echo ""
        read -p "请输入实验名称: " exp_name
        python experiment_management/scripts/evaluate_experiment.py $exp_name
        ;;
    3)
        echo ""
        echo "将运行所有实验的训练和评估..."
        read -p "确认继续? (y/n): " confirm
        if [ "$confirm" == "y" ]; then
            python experiment_management/scripts/run_all_experiments.py
        fi
        ;;
    4)
        echo ""
        echo "将训练所有实验..."
        read -p "确认继续? (y/n): " confirm
        if [ "$confirm" == "y" ]; then
            python experiment_management/scripts/run_all_experiments.py --train-only
        fi
        ;;
    5)
        echo ""
        echo "将评估所有实验..."
        read -p "确认继续? (y/n): " confirm
        if [ "$confirm" == "y" ]; then
            python experiment_management/scripts/run_all_experiments.py --eval-only
        fi
        ;;
    6)
        echo ""
        echo "保存所有实验结果..."
        python experiment_management/scripts/save_experiment_results_enhanced.py
        ;;
    7)
        echo ""
        python -c "
import json
with open('experiment_management/configs/experiments_config.json') as f:
    config = json.load(f)
    print('数据集:', config['dataset'])
    print('模型:', config['model'])
    print('\n实验列表:')
    for key, exp in config['experiments'].items():
        print(f'  {key}: {exp[\"description\"]}')
        print(f'    学习率: {exp[\"params\"][\"lr\"]}')
        print(f'    Decoder Embed Dim: {exp[\"params\"][\"decoder_embed_dim\"]}')
        print(f'    Dropout: {exp[\"params\"][\"dropout_ratio\"]}')
        print()
        "
        ;;
    *)
        echo "无效选择"
        ;;
esac

