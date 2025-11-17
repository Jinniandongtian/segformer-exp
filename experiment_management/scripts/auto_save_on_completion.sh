#!/bin/bash
# 自动检测训练完成并保存实验结果
# 用法: ./auto_save_on_completion.sh [experiment_key1] [experiment_key2] ...
# 如果不指定实验，则检查所有实验

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/miniconda3")

# 如果指定了实验，只处理这些实验；否则处理所有实验
if [ $# -gt 0 ]; then
    EXPERIMENTS=("$@")
else
    # 从配置文件读取所有实验
    EXPERIMENTS=$(python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(' '.join(data['experiments'].keys()))
" 2>/dev/null)
    EXPERIMENTS=($EXPERIMENTS)
fi

echo "=========================================="
echo "自动保存实验结果"
echo "=========================================="
echo ""

for exp_key in "${EXPERIMENTS[@]}"; do
    echo "检查实验: $exp_key"
    
    # 获取工作目录
    work_dir=$(cd /root/autodl-tmp/SegFormer-master && python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(data['experiments']['$exp_key']['work_dir'])
" 2>/dev/null)
    
    if [ -z "$work_dir" ]; then
        echo "  ⚠️  找不到实验配置，跳过"
        continue
    fi
    
    work_dir_path="work_dirs/$(basename $work_dir)"
    
    if [ ! -d "$work_dir_path" ]; then
        echo "  ⚠️  工作目录不存在: $work_dir_path"
        continue
    fi
    
    # 检查训练是否完成（检查是否有iter_160000.pth或latest.pth指向160000）
    latest_ckpt=$(ls -t "$work_dir_path"/iter_*.pth 2>/dev/null | head -1)
    if [ -z "$latest_ckpt" ]; then
        echo "  ⚠️  没有找到检查点，训练可能未开始"
        continue
    fi
    
    iter_num=$(basename "$latest_ckpt" | sed 's/iter_\([0-9]*\)\.pth/\1/')
    
    # 检查是否达到160000迭代
    if [ "$iter_num" -ge 160000 ]; then
        echo "  ✅ 训练已完成 (iter_$iter_num)"
        
        # 检查是否已经保存过结果
        exp_name=$(cd /root/autodl-tmp/SegFormer-master && python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    print(data['experiments']['$exp_key'].get('name', '$exp_key'))
" 2>/dev/null)
        
        # 检查结果目录是否存在
        results_dir=$(cd /root/autodl-tmp/SegFormer-master && python3 -c "
import json
from pathlib import Path
config_file = Path('experiment_management/configs/experiments_config.json')
with open(config_file) as f:
    data = json.load(f)
    exp_data = data['experiments']['$exp_key']
    params = exp_data.get('params', {})
    dataset = data.get('dataset', 'ade20k')
    exp_name = exp_data.get('name', '$exp_key')
    lr = params.get('lr', 0.00006)
    embed_dim = params.get('decoder_embed_dim', 256)
    dropout = params.get('dropout_ratio', 0.1)
    folder_name = f'{dataset}_{exp_name}_lr{lr}_embed{embed_dim}_drop{dropout}_segformer_b1'
    print(f'experiment_results/{folder_name}')
" 2>/dev/null)
        
        if [ -d "$results_dir" ] && [ -f "$results_dir/experiment_summary.json" ]; then
            echo "  ℹ️  结果已保存，跳过"
        else
            echo "  📦 开始保存实验结果..."
            
            # 运行保存脚本
            source $CONDA_BASE/etc/profile.d/conda.sh
            conda activate segformer
            
            # 使用save_single_experiment.py保存单个实验
            python3 experiment_management/scripts/save_single_experiment.py "$exp_key"
            
            echo "  ✅ 结果保存完成"
            
            # 检查是否需要评估
            if [ ! -d "$work_dir_path/evaluation" ] || [ ! -f "$work_dir_path/evaluation/metrics.txt" ]; then
                echo "  📊 开始评估模型..."
                python3 experiment_management/scripts/evaluate_experiment.py "$exp_key"
            else
                echo "  ℹ️  评估已完成，跳过"
            fi
        fi
    else
        echo "  ⏳ 训练进行中 (iter_$iter_num/160000)"
    fi
    echo ""
done

echo "=========================================="
echo "✅ 检查完成"
echo "=========================================="

