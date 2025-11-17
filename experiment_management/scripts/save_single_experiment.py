#!/usr/bin/env python3
"""
保存单个实验的结果
用法: python save_single_experiment.py <experiment_key>
"""

import sys
import json
from pathlib import Path

# 导入保存函数
from save_experiment_results_enhanced import save_experiment_results

def main():
    if len(sys.argv) < 2:
        print("用法: python save_single_experiment.py <experiment_key> [config_file]")
        print("示例: python save_single_experiment.py lr_exp1")
        print("示例: python save_single_experiment.py baseline experiment_management/configs/coco2017_experiments_config.json")
        sys.exit(1)
    
    exp_key = sys.argv[1]
    
    # 获取项目根目录
    project_root = Path(__file__).parent.parent.parent
    
    # 加载实验配置 - 支持指定配置文件
    if len(sys.argv) > 2:
        config_file = Path(sys.argv[2])
        if not config_file.is_absolute():
            config_file = project_root / config_file
    else:
        # 默认使用ADE20K配置
        config_file = project_root / 'experiment_management' / 'configs' / 'experiments_config.json'
    
    if not config_file.exists():
        print(f"❌ 找不到实验配置文件: {config_file}")
        sys.exit(1)
    
    with open(config_file) as f:
        experiments_config = json.load(f)
    
    experiments = experiments_config.get('experiments', {})
    
    if exp_key not in experiments:
        print(f"❌ 找不到实验: {exp_key}")
        print(f"可用实验: {', '.join(experiments.keys())}")
        sys.exit(1)
    
    exp_data = experiments[exp_key]
    exp_name = exp_data.get('name', exp_key)
    config_path = project_root / exp_data['config']
    work_dir = project_root / exp_data['work_dir']
    
    if not config_path.exists():
        print(f"❌ 配置文件不存在: {config_path}")
        sys.exit(1)
    
    if not work_dir.exists():
        print(f"❌ 工作目录不存在: {work_dir}")
        sys.exit(1)
    
    print(f"\n{'='*80}")
    print(f"保存实验: {exp_key}")
    print(f"{'='*80}\n")
    
    # 保存实验结果
    try:
        results_dir = save_experiment_results(work_dir, config_path, exp_name, config_file)
        print(f"\n✅ 实验 {exp_key} 的结果已保存到: {results_dir}")
        return 0
    except Exception as e:
        print(f"\n❌ 保存失败: {e}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == '__main__':
    sys.path.insert(0, str(Path(__file__).parent))
    sys.exit(main())

