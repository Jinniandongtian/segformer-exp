#!/usr/bin/env python3
"""
SegFormer训练结果保存脚本
保存所有实验数据、结果和图表
"""

import os
import json
import shutil
import re
from pathlib import Path
from datetime import datetime
import matplotlib.pyplot as plt
import matplotlib
matplotlib.use('Agg')  # 使用非交互式后端

def parse_training_log(log_file):
    """解析训练日志，提取损失和准确率"""
    iterations = []
    losses = []
    accuracies = []
    learning_rates = []
    
    with open(log_file, 'r') as f:
        for line in f:
            # 匹配迭代信息 - 更灵活的匹配模式
            # 格式: Iter [100/160000]	lr: 3.958e-06, eta: 7:51:01, time: 0.166, data_time: 0.008, memory: 2525, decode.loss_seg: 3.7752, decode.acc_seg: 7.5714, loss: 3.7752
            match = re.search(r'Iter\s+\[(\d+)/\d+\].*?lr:\s+([\d.e-]+).*?loss_seg:\s+([\d.]+).*?acc_seg:\s+([\d.]+)', line)
            if match:
                iterations.append(int(match.group(1)))
                learning_rates.append(float(match.group(2)))
                losses.append(float(match.group(3)))
                accuracies.append(float(match.group(4)))
    
    return {
        'iterations': iterations,
        'losses': losses,
        'accuracies': accuracies,
        'learning_rates': learning_rates
    }

def plot_training_curves(data, save_dir):
    """绘制训练曲线"""
    iterations = data['iterations']
    losses = data['losses']
    accuracies = data['accuracies']
    learning_rates = data['learning_rates']
    
    if not iterations:
        print("警告: 没有找到训练数据")
        return
    
    # 创建图表
    fig, axes = plt.subplots(2, 2, figsize=(15, 10))
    fig.suptitle('SegFormer Training Curves', fontsize=16, fontweight='bold')
    
    # 损失曲线
    axes[0, 0].plot(iterations, losses, 'b-', linewidth=1.5, alpha=0.7)
    axes[0, 0].set_xlabel('Iteration')
    axes[0, 0].set_ylabel('Loss')
    axes[0, 0].set_title('Training Loss')
    axes[0, 0].grid(True, alpha=0.3)
    
    # 准确率曲线
    axes[0, 1].plot(iterations, accuracies, 'g-', linewidth=1.5, alpha=0.7)
    axes[0, 1].set_xlabel('Iteration')
    axes[0, 1].set_ylabel('Accuracy (%)')
    axes[0, 1].set_title('Training Accuracy')
    axes[0, 1].grid(True, alpha=0.3)
    
    # 学习率曲线
    axes[1, 0].plot(iterations, learning_rates, 'r-', linewidth=1.5, alpha=0.7)
    axes[1, 0].set_xlabel('Iteration')
    axes[1, 0].set_ylabel('Learning Rate')
    axes[1, 0].set_title('Learning Rate Schedule')
    axes[1, 0].set_yscale('log')
    axes[1, 0].grid(True, alpha=0.3)
    
    # 损失vs准确率
    axes[1, 1].scatter(losses, accuracies, alpha=0.5, s=10)
    axes[1, 1].set_xlabel('Loss')
    axes[1, 1].set_ylabel('Accuracy (%)')
    axes[1, 1].set_title('Loss vs Accuracy')
    axes[1, 1].grid(True, alpha=0.3)
    
    plt.tight_layout()
    plt.savefig(os.path.join(save_dir, 'training_curves.png'), dpi=300, bbox_inches='tight')
    plt.close()
    
    print(f"✅ 训练曲线已保存: {save_dir}/training_curves.png")

def extract_evaluation_results(eval_file):
    """提取评估结果"""
    results = {}
    if not os.path.exists(eval_file):
        return results
    
    with open(eval_file, 'r') as f:
        content = f.read()
        
        # 提取mIoU
        miou_match = re.search(r'mIoU.*?(\d+\.\d+)', content)
        if miou_match:
            results['mIoU'] = float(miou_match.group(1))
        
        # 提取各个类别的IoU
        class_iou = {}
        for line in content.split('\n'):
            match = re.search(r'(\d+):\s+([\d.]+)', line)
            if match:
                class_iou[int(match.group(1))] = float(match.group(2))
        
        if class_iou:
            results['class_IoU'] = class_iou
    
    return results

def save_experiment_results(work_dir, experiment_name):
    """保存实验结果"""
    work_dir = Path(work_dir)
    results_dir = work_dir.parent / 'experiment_results' / experiment_name
    results_dir.mkdir(parents=True, exist_ok=True)
    
    print(f"\n{'='*60}")
    print(f"保存实验: {experiment_name}")
    print(f"{'='*60}")
    
    # 1. 保存检查点
    checkpoint_dir = results_dir / 'checkpoints'
    checkpoint_dir.mkdir(exist_ok=True)
    
    checkpoints = list(work_dir.glob('*.pth'))
    if checkpoints:
        print(f"\n📦 保存检查点 ({len(checkpoints)} 个)...")
        for ckpt in checkpoints:
            shutil.copy2(ckpt, checkpoint_dir / ckpt.name)
        print(f"✅ 检查点已保存到: {checkpoint_dir}")
    
    # 2. 保存训练日志
    log_dir = results_dir / 'logs'
    log_dir.mkdir(exist_ok=True)
    
    training_log = work_dir / 'training.log'
    if training_log.exists():
        shutil.copy2(training_log, log_dir / 'training.log')
        print(f"✅ 训练日志已保存: {log_dir}/training.log")
        
        # 解析日志并生成图表
        print("\n📊 生成训练曲线...")
        data = parse_training_log(training_log)
        plot_training_curves(data, log_dir)
        
        # 保存训练数据为JSON
        with open(log_dir / 'training_data.json', 'w') as f:
            json.dump(data, f, indent=2)
    
    # 3. 保存评估结果
    eval_dir = work_dir / 'evaluation'
    if eval_dir.exists():
        results_eval_dir = results_dir / 'evaluation'
        shutil.copytree(eval_dir, results_eval_dir, dirs_exist_ok=True)
        print(f"✅ 评估结果已保存: {results_eval_dir}")
        
        # 提取评估指标
        metrics_file = eval_dir / 'metrics.txt'
        if metrics_file.exists():
            eval_results = extract_evaluation_results(metrics_file)
            with open(results_eval_dir / 'metrics.json', 'w') as f:
                json.dump(eval_results, f, indent=2)
    
    # 4. 保存配置文件
    config_dir = results_dir / 'configs'
    config_dir.mkdir(exist_ok=True)
    
    config_file = work_dir / '*.py'
    configs = list(work_dir.glob('*.py'))
    if configs:
        for cfg in configs:
            shutil.copy2(cfg, config_dir / cfg.name)
        print(f"✅ 配置文件已保存: {config_dir}")
    
    # 5. 生成实验摘要
    summary = {
        'experiment_name': experiment_name,
        'work_dir': str(work_dir),
        'save_time': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        'checkpoints': [c.name for c in checkpoints],
        'training_iterations': data.get('iterations', [])[-1] if data.get('iterations') else None,
        'final_loss': data.get('losses', [])[-1] if data.get('losses') else None,
        'final_accuracy': data.get('accuracies', [])[-1] if data.get('accuracies') else None,
    }
    
    # 添加评估结果
    if eval_dir.exists():
        metrics_file = eval_dir / 'metrics.txt'
        if metrics_file.exists():
            eval_results = extract_evaluation_results(metrics_file)
            summary['evaluation'] = eval_results
    
    summary_file = results_dir / 'experiment_summary.json'
    with open(summary_file, 'w') as f:
        json.dump(summary, f, indent=2)
    
    print(f"\n✅ 实验摘要已保存: {summary_file}")
    print(f"\n{'='*60}")
    print(f"✅ 实验 {experiment_name} 的所有结果已保存到: {results_dir}")
    print(f"{'='*60}\n")
    
    return results_dir

def main():
    """主函数"""
    project_root = Path(__file__).parent.parent
    
    # 查找所有实验目录
    work_dirs = project_root / 'work_dirs'
    if not work_dirs.exists():
        print("❌ 找不到work_dirs目录")
        return
    
    experiments = []
    for exp_dir in work_dirs.iterdir():
        if exp_dir.is_dir() and (exp_dir / 'training.log').exists():
            experiments.append(exp_dir.name)
    
    if not experiments:
        print("❌ 没有找到已训练的实验")
        return
    
    print(f"\n找到 {len(experiments)} 个实验:")
    for exp in experiments:
        print(f"  - {exp}")
    
    # 保存所有实验结果
    saved_experiments = []
    for exp_name in experiments:
        try:
            results_dir = save_experiment_results(work_dirs / exp_name, exp_name)
            saved_experiments.append(str(results_dir))
        except Exception as e:
            print(f"❌ 保存实验 {exp_name} 时出错: {e}")
            import traceback
            traceback.print_exc()
    
    # 生成总摘要
    if saved_experiments:
        summary_file = work_dirs / 'experiment_results' / 'all_experiments_summary.txt'
        summary_file.parent.mkdir(exist_ok=True)
        
        with open(summary_file, 'w') as f:
            f.write("="*60 + "\n")
            f.write("SegFormer ADE20K 所有实验结果汇总\n")
            f.write("="*60 + "\n")
            f.write(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n\n")
            
            for exp_dir in saved_experiments:
                exp_name = Path(exp_dir).name
                summary_json = Path(exp_dir) / 'experiment_summary.json'
                if summary_json.exists():
                    with open(summary_json) as sf:
                        exp_summary = json.load(sf)
                        f.write(f"\n实验: {exp_name}\n")
                        f.write(f"  训练迭代: {exp_summary.get('training_iterations', 'N/A')}\n")
                        f.write(f"  最终损失: {exp_summary.get('final_loss', 'N/A'):.4f}\n" if exp_summary.get('final_loss') else "  最终损失: N/A\n")
                        f.write(f"  最终准确率: {exp_summary.get('final_accuracy', 'N/A'):.2f}%\n" if exp_summary.get('final_accuracy') else "  最终准确率: N/A\n")
                        if 'evaluation' in exp_summary and 'mIoU' in exp_summary['evaluation']:
                            f.write(f"  mIoU: {exp_summary['evaluation']['mIoU']:.4f}\n")
                        f.write(f"  结果目录: {exp_dir}\n")
        
        print(f"\n✅ 总摘要已保存: {summary_file}")

if __name__ == '__main__':
    main()

