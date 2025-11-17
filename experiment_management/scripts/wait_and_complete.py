#!/usr/bin/env python3
"""
等待训练完成，然后保存结果并评估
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
    if latest_link.exists():
        if latest_link.is_symlink():
            target = latest_link.resolve()
            if f'iter_{target_iter}' in str(target):
                return True
        else:
            # 如果是文件，检查内容
            import os
            if os.path.getsize(latest_link) > 0:
                # 检查日志最后几行
                log_file = work_dir / 'training.log'
                if log_file.exists():
                    with open(log_file, 'r') as f:
                        lines = f.readlines()
                        if lines:
                            last_line = lines[-1]
                            if f'iter_{target_iter}' in last_line or 'Training completed' in last_line:
                                return True
    
    return False

def wait_and_complete(exp_key, config_file_path=None, check_interval=300):
    """等待训练完成，然后保存结果并评估"""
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
    work_dir = project_root / exp_data['work_dir']
    
    print(f"\n{'='*80}")
    print(f"等待训练完成: {exp_key}")
    print(f"工作目录: {work_dir}")
    print(f"{'='*80}\n")
    
    # 等待训练完成
    print("监控训练进度...")
    check_count = 0
    while True:
        check_count += 1
        if check_training_complete(work_dir):
            print("\n✅ 训练已完成！")
            break
        
        # 显示当前进度
        checkpoints = list(work_dir.glob('iter_*.pth'))
        if checkpoints:
            latest = max(checkpoints, key=lambda p: int(p.stem.split('_')[1]))
            iter_num = latest.stem.split('_')[1]
            print(f"   [{check_count}] 当前迭代: {iter_num} / 160000", end='\r')
        
        time.sleep(check_interval)
    
    print("\n")
    
    # 保存结果并评估
    print("开始保存结果和评估...")
    complete_cmd = f"python {project_root}/experiment_management/scripts/complete_experiment.py {exp_key} {config_file}"
    try:
        subprocess.run(complete_cmd, shell=True, check=True, cwd=project_root)
        print("\n✅ 所有任务完成！")
        return True
    except subprocess.CalledProcessError as e:
        print(f"\n❌ 完成任务时出错: {e}")
        return False

if __name__ == '__main__':
    if len(sys.argv) < 2:
        print("用法: python wait_and_complete.py <experiment_key> [config_file] [check_interval]")
        print("示例: python wait_and_complete.py ablation_exp2")
        sys.exit(1)
    
    exp_key = sys.argv[1]
    config_file = sys.argv[2] if len(sys.argv) > 2 else None
    check_interval = int(sys.argv[3]) if len(sys.argv) > 3 else 300
    
    success = wait_and_complete(exp_key, config_file, check_interval)
    sys.exit(0 if success else 1)

