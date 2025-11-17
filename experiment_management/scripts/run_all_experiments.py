#!/usr/bin/env python3
"""
运行所有实验：训练和评估
"""

import json
import sys
import subprocess
from pathlib import Path
import time

def run_all_experiments(train_only=False, eval_only=False):
    """运行所有实验"""
    # 获取项目根目录（experiment_management的父目录）
    project_root = Path(__file__).parent.parent.parent
    config_file = project_root / 'experiment_management' / 'configs' / 'experiments_config.json'
    
    if not config_file.exists():
        print(f"❌ 找不到实验配置文件: {config_file}")
        return False
    
    with open(config_file) as f:
        experiments_config = json.load(f)
    
    dataset = experiments_config.get('dataset', 'ade20k')
    experiments = experiments_config.get('experiments', {})
    
    print(f"\n{'='*80}")
    print(f"SegFormer {dataset.upper()} 实验计划")
    print(f"{'='*80}")
    print(f"\n找到 {len(experiments)} 个实验:")
    for exp_key, exp_data in experiments.items():
        print(f"  - {exp_key}: {exp_data.get('description', '')}")
    
    if train_only and eval_only:
        print("\n❌ 不能同时指定 --train-only 和 --eval-only")
        return False
    
    # 执行实验
    for exp_key, exp_data in experiments.items():
        print(f"\n{'='*80}")
        print(f"处理实验: {exp_key}")
        print(f"{'='*80}")
        
        # 训练
        if not eval_only:
            print(f"\n📚 开始训练: {exp_key}")
            train_cmd = f"python {Path(__file__).parent}/train_experiment.py {exp_key}"
            try:
                result = subprocess.run(train_cmd, shell=True, check=True, cwd=project_root)
                if result.returncode != 0:
                    print(f"⚠️  训练 {exp_key} 失败，跳过评估")
                    continue
            except subprocess.CalledProcessError:
                print(f"⚠️  训练 {exp_key} 失败，跳过评估")
                continue
        
        # 评估
        if not train_only:
            print(f"\n📊 开始评估: {exp_key}")
            eval_cmd = f"python {Path(__file__).parent}/evaluate_experiment.py {exp_key}"
            try:
                subprocess.run(eval_cmd, shell=True, check=True, cwd=project_root)
            except subprocess.CalledProcessError:
                print(f"⚠️  评估 {exp_key} 失败")
        
        print(f"\n✅ 实验 {exp_key} 完成")
        time.sleep(2)  # 短暂休息
    
    # 保存所有结果
    print(f"\n{'='*80}")
    print("保存所有实验结果...")
    print(f"{'='*80}")
    save_cmd = f"python {Path(__file__).parent}/save_experiment_results_enhanced.py"
    try:
        subprocess.run(save_cmd, shell=True, check=True, cwd=project_root)
    except subprocess.CalledProcessError:
        print("⚠️  保存结果时出现错误")
    
    print(f"\n{'='*80}")
    print("✅ 所有实验完成！")
    print(f"{'='*80}")
    return True

if __name__ == '__main__':
    train_only = '--train-only' in sys.argv
    eval_only = '--eval-only' in sys.argv
    
    success = run_all_experiments(train_only=train_only, eval_only=eval_only)
    sys.exit(0 if success else 1)

