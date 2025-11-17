#!/usr/bin/env python3
"""
评估单个实验
"""

import json
import sys
import subprocess
import shutil
import re
from pathlib import Path

def get_experiment_results_folder(exp_data, exp_key, project_root, experiments_config=None):
    """根据实验配置确定experiment_results文件夹名（与save_experiment_results_enhanced.py保持一致）"""
    # 从实验配置中获取参数
    params = exp_data.get('params', {})
    
    # 获取数据集名称（优先从experiments_config获取）
    if experiments_config:
        dataset = experiments_config.get('dataset', 'ade20k')
    else:
        dataset = exp_data.get('dataset', 'ade20k')
        if not dataset:
            # 从work_dir中提取
            work_dir_str = exp_data.get('work_dir', '')
            if 'ade20k' in work_dir_str.lower():
                dataset = 'ade20k'
            elif 'coco' in work_dir_str.lower():
                dataset = 'coco'
            else:
                dataset = 'ade20k'
    
    # 获取实验名称
    exp_name = exp_data.get('name', exp_key)
    
    # 从配置文件中读取参数（与save_experiment_results_enhanced.py保持一致）
    # 直接使用params中的值，Python会自动将float转换为字符串（如0.00006 -> "6e-05"）
    lr = params.get('lr', 0.00006)
    embed_dim = params.get('decoder_embed_dim', 256)
    dropout = params.get('dropout_ratio', 0.1)
    
    # 格式化参数（与save_experiment_results_enhanced.py保持一致）
    # 直接使用str()，Python会自动将float转换为科学计数法字符串
    lr_str = str(lr)
    
    # 构建文件夹名：数据集_实验名_参数_模型
    folder_name = f"{dataset}_{exp_name}_lr{lr_str}_embed{embed_dim}_drop{dropout}_segformer_b1"
    
    return project_root / 'experiment_results' / folder_name

def evaluate_experiment(exp_key, config_file_path=None):
    """评估指定的实验"""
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
    
    # 检查检查点
    checkpoint = work_dir / 'latest.pth'
    if not checkpoint.exists():
        # 尝试找最新的检查点
        checkpoints = list(work_dir.glob('iter_*.pth'))
        if checkpoints:
            checkpoint = max(checkpoints, key=lambda p: p.stat().st_mtime)
        else:
            print(f"❌ 找不到检查点文件: {work_dir}")
            return False
    
    # 创建评估目录
    eval_dir = work_dir / 'evaluation'
    eval_dir.mkdir(exist_ok=True)
    
    print(f"\n{'='*80}")
    print(f"开始评估实验: {exp_key}")
    print(f"配置文件: {config_path}")
    print(f"检查点: {checkpoint}")
    print(f"评估结果目录: {eval_dir}")
    print(f"{'='*80}\n")
    
    # 激活conda环境并评估
    import os
    conda_base = os.popen('conda info --base 2>/dev/null').read().strip()
    if not conda_base:
        conda_base = os.path.expanduser('~/miniconda3')
    
    cmd = f"""
    bash -c "source {conda_base}/etc/profile.d/conda.sh && \
    conda activate segformer && \
    cd {project_root} && \
    python tools/test.py {config_path} {checkpoint} --eval mIoU --eval-options 'classwise=True' 2>&1 | tee {eval_dir}/metrics.txt"
    """
    
    try:
        subprocess.run(cmd, shell=True, check=True, executable='/bin/bash')
        print(f"\n✅ 实验 {exp_key} 评估完成！")
        
        # 将评估结果复制到experiment_results文件夹
        results_dir = get_experiment_results_folder(exp_data, exp_key, project_root, experiments_config)
        results_dir.mkdir(parents=True, exist_ok=True)
        results_eval_dir = results_dir / 'evaluation'
        
        if eval_dir.exists():
            # 复制整个evaluation目录
            if results_eval_dir.exists():
                shutil.rmtree(results_eval_dir)
            shutil.copytree(eval_dir, results_eval_dir)
            print(f"✅ 评估结果已保存到: {results_eval_dir}")
            
            # 提取并保存评估指标为JSON格式
            metrics_file = eval_dir / 'metrics.txt'
            if metrics_file.exists():
                eval_results = extract_evaluation_results(metrics_file)
                with open(results_eval_dir / 'metrics.json', 'w') as f:
                    json.dump(eval_results, f, indent=2)
                print(f"✅ 评估指标已保存为JSON格式")
        
        return True
    except subprocess.CalledProcessError as e:
        print(f"\n❌ 评估失败: {e}")
        return False

def extract_evaluation_results(metrics_file):
    """从metrics.txt文件中提取评估结果"""
    results = {}
    
    try:
        with open(metrics_file, 'r') as f:
            content = f.read()
        
        # 提取mIoU, mAcc, aAcc
        mIoU_match = re.search(r'\|\s+global\s+\|\s+([\d.]+)\s+\|\s+([\d.]+)\s+\|\s+([\d.]+)\s+\|', content)
        if mIoU_match:
            results['mIoU'] = float(mIoU_match.group(1))
            results['mAcc'] = float(mIoU_match.group(2))
            results['aAcc'] = float(mIoU_match.group(3))
        
        # 提取每个类别的IoU和Acc
        class_results = {}
        class_pattern = r'\|\s+([^|]+?)\s+\|\s+([\d.]+)\s+\|\s+([\d.]+)\s+\|'
        for match in re.finditer(class_pattern, content):
            class_name = match.group(1).strip()
            iou = float(match.group(2))
            acc = float(match.group(3))
            class_results[class_name] = {'IoU': iou, 'Acc': acc}
        
        if class_results:
            results['per_class'] = class_results
        
    except Exception as e:
        print(f"⚠️  提取评估结果时出错: {e}")
    
    return results

if __name__ == '__main__':
    if len(sys.argv) < 2:
        print("用法: python evaluate_experiment.py <experiment_key> [config_file]")
        print("示例: python evaluate_experiment.py baseline")
        print("示例: python evaluate_experiment.py baseline experiment_management/configs/coco2017_experiments_config.json")
        sys.exit(1)
    
    exp_key = sys.argv[1]
    config_file = sys.argv[2] if len(sys.argv) > 2 else None
    success = evaluate_experiment(exp_key, config_file)
    sys.exit(0 if success else 1)

