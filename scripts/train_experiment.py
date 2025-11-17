#!/usr/bin/env python3
"""
训练单个实验
"""

import json
import sys
import subprocess
from pathlib import Path

def train_experiment(exp_key):
    """训练指定的实验"""
    project_root = Path(__file__).parent.parent
    config_file = project_root / 'experiments_config.json'
    
    if not config_file.exists():
        print(f"❌ 找不到实验配置文件: {config_file}")
        return False
    
    with open(config_file) as f:
        experiments_config = json.load(f)
    
    experiments = experiments_config.get('experiments', {})
    
    if exp_key not in experiments:
        print(f"❌ 找不到实验: {exp_key}")
        print(f"可用实验: {', '.join(experiments.keys())}")
        return False
    
    exp_data = experiments[exp_key]
    config_path = project_root / exp_data['config']
    work_dir = project_root / exp_data['work_dir']
    
    if not config_path.exists():
        print(f"❌ 配置文件不存在: {config_path}")
        return False
    
    # 创建工作目录
    work_dir.mkdir(parents=True, exist_ok=True)
    
    print(f"\n{'='*80}")
    print(f"开始训练实验: {exp_key}")
    print(f"描述: {exp_data.get('description', '')}")
    print(f"配置文件: {config_path}")
    print(f"工作目录: {work_dir}")
    print(f"{'='*80}\n")
    
    # 激活conda环境并训练
    cmd = f"""
    source $(conda info --base)/etc/profile.d/conda.sh && \
    conda activate segformer && \
    python tools/train.py {config_path} --work-dir {work_dir} 2>&1 | tee {work_dir}/training.log
    """
    
    try:
        subprocess.run(cmd, shell=True, check=True)
        print(f"\n✅ 实验 {exp_key} 训练完成！")
        return True
    except subprocess.CalledProcessError as e:
        print(f"\n❌ 训练失败: {e}")
        return False

if __name__ == '__main__':
    if len(sys.argv) < 2:
        print("用法: python train_experiment.py <experiment_key>")
        print("示例: python train_experiment.py baseline")
        sys.exit(1)
    
    exp_key = sys.argv[1]
    success = train_experiment(exp_key)
    sys.exit(0 if success else 1)

