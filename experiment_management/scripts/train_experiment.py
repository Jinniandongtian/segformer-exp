#!/usr/bin/env python3
"""
训练单个实验
"""

import json
import sys
import subprocess
from pathlib import Path

def train_experiment(exp_key, config_file_path=None):
    """训练指定的实验"""
    # 获取项目根目录（experiment_management的父目录）
    project_root = Path(__file__).parent.parent.parent
    
    # 支持指定配置文件
    if config_file_path:
        config_file = Path(config_file_path)
        if not config_file.is_absolute():
            config_file = project_root / config_file
    else:
        # 默认使用ADE20K配置（experiments_config.json）
        config_file = project_root / 'experiment_management' / 'configs' / 'experiments_config.json'
    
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
    
    # 检查是否有检查点可以恢复
    import glob
    checkpoints = sorted(glob.glob(str(work_dir / 'iter_*.pth')), 
                         key=lambda x: int(x.split('iter_')[-1].split('.')[0]))
    resume_from = None
    if checkpoints:
        latest_checkpoint = checkpoints[-1]
        resume_from = latest_checkpoint
        print(f"✅ 找到检查点: {latest_checkpoint}")
        iter_num = latest_checkpoint.split('iter_')[-1].split('.')[0]
        print(f"   将从迭代 {iter_num} 恢复训练")
    else:
        print("ℹ️  未找到检查点，将从头开始训练")
    
    print(f"\n{'='*80}")
    print(f"开始训练实验: {exp_key}")
    print(f"描述: {exp_data.get('description', '')}")
    print(f"配置文件: {config_path}")
    print(f"工作目录: {work_dir}")
    if resume_from:
        print(f"恢复检查点: {resume_from}")
    print(f"{'='*80}\n")
    
    # 激活conda环境并训练
    import os
    conda_base = os.popen('conda info --base 2>/dev/null').read().strip()
    if not conda_base:
        conda_base = os.path.expanduser('~/miniconda3')
    
    # 构建训练命令
    # 使用 unbuffered Python 确保日志实时写入
    resume_arg = f"--resume-from {resume_from}" if resume_from else ""
    cmd = f"""source {conda_base}/etc/profile.d/conda.sh && \
conda activate segformer && \
cd {project_root} && \
python -u tools/train.py {config_path} --work-dir {work_dir} {resume_arg} 2>&1 | tee -a {work_dir}/training.log"""
    
    try:
        subprocess.run(cmd, shell=True, check=True, executable='/bin/bash')
        print(f"\n✅ 实验 {exp_key} 训练完成！")
        return True
    except subprocess.CalledProcessError as e:
        print(f"\n❌ 训练失败: {e}")
        return False

if __name__ == '__main__':
    if len(sys.argv) < 2:
        print("用法: python train_experiment.py <experiment_key> [config_file]")
        print("示例: python train_experiment.py baseline")
        print("示例: python train_experiment.py baseline experiment_management/configs/coco2017_experiments_config.json")
        sys.exit(1)
    
    exp_key = sys.argv[1]
    config_file = sys.argv[2] if len(sys.argv) > 2 else None
    success = train_experiment(exp_key, config_file)
    sys.exit(0 if success else 1)

