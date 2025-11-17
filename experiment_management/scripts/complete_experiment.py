#!/usr/bin/env python3
"""
完成实验：训练完成后保存结果并评估
"""

import json
import sys
import subprocess
import time
from pathlib import Path

def check_training_complete(work_dir, target_iter=160000):
    """检查训练是否完成"""
    work_dir = Path(work_dir)
    
    # 检查是否有iter_160000.pth
    final_checkpoint = work_dir / f'iter_{target_iter}.pth'
    if final_checkpoint.exists():
        return True
    
    # 检查latest.pth是否指向iter_160000
    latest_link = work_dir / 'latest.pth'
    if latest_link.exists() and latest_link.is_symlink():
        target = latest_link.resolve()
        if f'iter_{target_iter}' in str(target):
            return True
    
    return False

def complete_experiment(exp_key, config_file_path=None):
    """完成实验：保存结果并评估"""
    project_root = Path(__file__).parent.parent.parent
    
    # 加载配置
    if config_file_path:
        config_file = Path(config_file_path)
        if not config_file.is_absolute():
            config_file = project_root / config_file
    else:
        config_file = project_root / 'experiment_management' / 'configs' / 'coco2017_experiments_config.json'
    
    with open(config_file) as f:
        experiments_config = json.load(f)
    
    experiments = experiments_config.get('experiments', {})
    
    if exp_key not in experiments:
        print(f"❌ 找不到实验: {exp_key}")
        return False
    
    exp_data = experiments[exp_key]
    config_path = project_root / exp_data['config']
    work_dir = project_root / exp_data['work_dir']
    exp_name = exp_data.get('name', exp_key)
    
    print(f"\n{'='*80}")
    print(f"完成实验: {exp_key}")
    print(f"描述: {exp_data.get('description', '')}")
    print(f"{'='*80}\n")
    
    # 1. 检查训练是否完成
    print("1. 检查训练状态...")
    if not check_training_complete(work_dir):
        print("   ⚠ 训练似乎未完成，但继续处理...")
    else:
        print("   ✓ 训练已完成")
    
    # 2. 保存实验结果
    print("\n2. 保存实验结果...")
    save_cmd = f"python {project_root}/experiment_management/scripts/save_experiment_results_enhanced.py {config_file}"
    try:
        # 只保存当前实验
        import json as json_module
        temp_config = {**experiments_config}
        temp_config['experiments'] = {exp_key: exp_data}
        temp_config_file = project_root / 'experiment_management' / 'configs' / f'temp_{exp_key}_config.json'
        with open(temp_config_file, 'w') as f:
            json.dump(temp_config, f, indent=2)
        
        save_cmd = f"python {project_root}/experiment_management/scripts/save_experiment_results_enhanced.py {temp_config_file}"
        result = subprocess.run(save_cmd, shell=True, check=True, cwd=project_root)
        temp_config_file.unlink()  # 删除临时文件
        print("   ✓ 结果已保存")
    except subprocess.CalledProcessError as e:
        print(f"   ⚠ 保存结果时出错: {e}")
    
    # 3. 评估实验
    print("\n3. 评估实验...")
    eval_cmd = f"python {project_root}/experiment_management/scripts/evaluate_experiment.py {exp_key} {config_file}"
    try:
        subprocess.run(eval_cmd, shell=True, check=True, cwd=project_root)
        print("   ✓ 评估完成")
    except subprocess.CalledProcessError as e:
        print(f"   ⚠ 评估时出错: {e}")
    
    # 4. 再次保存评估结果
    print("\n4. 保存评估结果...")
    try:
        save_cmd = f"python {project_root}/experiment_management/scripts/save_experiment_results_enhanced.py {config_file}"
        temp_config = {**experiments_config}
        temp_config['experiments'] = {exp_key: exp_data}
        temp_config_file = project_root / 'experiment_management' / 'configs' / f'temp_{exp_key}_config.json'
        with open(temp_config_file, 'w') as f:
            json.dump(temp_config, f, indent=2)
        
        save_cmd = f"python {project_root}/experiment_management/scripts/save_experiment_results_enhanced.py {temp_config_file}"
        subprocess.run(save_cmd, shell=True, check=True, cwd=project_root)
        temp_config_file.unlink()
        print("   ✓ 评估结果已保存")
    except subprocess.CalledProcessError as e:
        print(f"   ⚠ 保存评估结果时出错: {e}")
    
    print(f"\n{'='*80}")
    print(f"✅ 实验 {exp_key} 完成！")
    print(f"{'='*80}\n")
    
    return True

if __name__ == '__main__':
    if len(sys.argv) < 2:
        print("用法: python complete_experiment.py <experiment_key> [config_file]")
        print("示例: python complete_experiment.py ablation_exp2")
        sys.exit(1)
    
    exp_key = sys.argv[1]
    config_file = sys.argv[2] if len(sys.argv) > 2 else None
    success = complete_experiment(exp_key, config_file)
    sys.exit(0 if success else 1)

