#!/usr/bin/env python3
"""
增强版SegFormer训练结果保存脚本
- 在图表上标记学习率和消融组件
- 使用规范的文件夹命名（数据集_实验类型_参数_模型）
- 每个实验单独保存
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
            # 匹配迭代信息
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

def plot_training_curves(data, save_dir, experiment_info):
    """绘制训练曲线，并在图表上标记学习率和消融组件"""
    iterations = data['iterations']
    losses = data['losses']
    accuracies = data['accuracies']
    learning_rates = data['learning_rates']
    
    if not iterations:
        print("警告: 没有找到训练数据")
        return
    
    # 提取实验信息
    lr = experiment_info.get('lr', 'N/A')
    decoder_embed_dim = experiment_info.get('decoder_embed_dim', 'N/A')
    dropout_ratio = experiment_info.get('dropout_ratio', 'N/A')
    dataset = experiment_info.get('dataset', 'ade20k')
    exp_name = experiment_info.get('name', 'experiment')
    ablation_components = experiment_info.get('ablation_components', {})
    ablation_note = ablation_components.get('ablation_note', '')
    
    # 创建图表
    fig, axes = plt.subplots(2, 2, figsize=(16, 12))
    
    # 设置总标题，包含所有关键信息
    title_parts = [
        f"Dataset: {dataset}",
        f"Experiment: {exp_name}",
        f"LR: {lr}",
        f"Decoder Embed Dim: {decoder_embed_dim}",
        f"Dropout: {dropout_ratio}"
    ]
    if ablation_note:
        title_parts.append(f"Ablation: {ablation_note}")
    fig.suptitle(' | '.join(title_parts), fontsize=14, fontweight='bold', y=0.995)
    
    # 损失曲线
    axes[0, 0].plot(iterations, losses, 'b-', linewidth=1.5, alpha=0.7)
    axes[0, 0].set_xlabel('Iteration', fontsize=11)
    axes[0, 0].set_ylabel('Loss', fontsize=11)
    axes[0, 0].set_title(f'Training Loss (LR={lr})', fontsize=12, fontweight='bold')
    axes[0, 0].grid(True, alpha=0.3)
    # 添加文本标注
    annotation_text = f'LR: {lr}\nEmbed Dim: {decoder_embed_dim}\nDropout: {dropout_ratio}'
    if ablation_note:
        annotation_text += f'\nAblation: {ablation_note}'
    axes[0, 0].text(0.02, 0.98, annotation_text,
                    transform=axes[0, 0].transAxes, fontsize=9,
                    verticalalignment='top', bbox=dict(boxstyle='round', facecolor='wheat', alpha=0.5))
    
    # 准确率曲线
    axes[0, 1].plot(iterations, accuracies, 'g-', linewidth=1.5, alpha=0.7)
    axes[0, 1].set_xlabel('Iteration', fontsize=11)
    axes[0, 1].set_ylabel('Accuracy (%)', fontsize=11)
    axes[0, 1].set_title(f'Training Accuracy (LR={lr})', fontsize=12, fontweight='bold')
    axes[0, 1].grid(True, alpha=0.3)
    axes[0, 1].text(0.02, 0.98, annotation_text,
                    transform=axes[0, 1].transAxes, fontsize=9,
                    verticalalignment='top', bbox=dict(boxstyle='round', facecolor='lightgreen', alpha=0.5))
    
    # 学习率曲线
    axes[1, 0].plot(iterations, learning_rates, 'r-', linewidth=1.5, alpha=0.7)
    axes[1, 0].set_xlabel('Iteration', fontsize=11)
    axes[1, 0].set_ylabel('Learning Rate', fontsize=11)
    axes[1, 0].set_title(f'Learning Rate Schedule (Initial LR={lr})', fontsize=12, fontweight='bold')
    axes[1, 0].set_yscale('log')
    axes[1, 0].grid(True, alpha=0.3)
    axes[1, 0].text(0.02, 0.98, f'Initial LR: {lr}',
                    transform=axes[1, 0].transAxes, fontsize=9,
                    verticalalignment='top', bbox=dict(boxstyle='round', facecolor='lightcoral', alpha=0.5))
    
    # 损失vs准确率
    axes[1, 1].scatter(losses, accuracies, alpha=0.5, s=10, c=iterations, cmap='viridis')
    axes[1, 1].set_xlabel('Loss', fontsize=11)
    axes[1, 1].set_ylabel('Accuracy (%)', fontsize=11)
    axes[1, 1].set_title('Loss vs Accuracy', fontsize=12, fontweight='bold')
    axes[1, 1].grid(True, alpha=0.3)
    cbar = plt.colorbar(axes[1, 1].collections[0], ax=axes[1, 1])
    cbar.set_label('Iteration', fontsize=9)
    axes[1, 1].text(0.02, 0.98, annotation_text,
                    transform=axes[1, 1].transAxes, fontsize=9,
                    verticalalignment='top', bbox=dict(boxstyle='round', facecolor='lightblue', alpha=0.5))
    
    plt.tight_layout(rect=[0, 0, 1, 0.98])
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

def load_experiment_config(config_file, config_json_file=None):
    """从配置文件或JSON加载实验信息"""
    exp_info = {}
    
    # 尝试从JSON加载 - 支持多个配置文件
    config_files_to_try = []
    if config_json_file:
        config_files_to_try.append(Path(config_json_file))
    config_files_to_try.append(Path(__file__).parent.parent.parent / 'experiment_management' / 'configs' / 'experiments_config.json')
    config_files_to_try.append(Path(__file__).parent.parent.parent / 'experiment_management' / 'configs' / 'coco2017_experiments_config.json')
    
    for json_file in config_files_to_try:
        if json_file.exists():
            with open(json_file) as f:
                configs = json.load(f)
                # 查找匹配的实验
                config_str = str(config_file).replace(str(Path(__file__).parent.parent.parent) + '/', '')
                for exp_key, exp_data in configs.get('experiments', {}).items():
                    if exp_data.get('config') == config_str:
                        exp_info = {
                            'dataset': configs.get('dataset', 'ade20k'),
                            'name': exp_data.get('name', ''),
                            'lr': exp_data.get('params', {}).get('lr', 'N/A'),
                            'decoder_embed_dim': exp_data.get('params', {}).get('decoder_embed_dim', 'N/A'),
                            'dropout_ratio': exp_data.get('params', {}).get('dropout_ratio', 'N/A'),
                            'ablation_components': exp_data.get('ablation_components', {}),
                        }
                        break
                if exp_info:
                    break
    
    # 如果JSON中没有，尝试从配置文件解析
    if not exp_info.get('lr') or exp_info.get('lr') == 'N/A':
        with open(config_file, 'r') as f:
            content = f.read()
            # 提取学习率
            lr_match = re.search(r'lr=([\d.e-]+)', content)
            if lr_match:
                exp_info['lr'] = float(lr_match.group(1))
            
            # 提取decoder embed dim
            embed_match = re.search(r'embed_dim=(\d+)', content)
            if embed_match:
                exp_info['decoder_embed_dim'] = int(embed_match.group(1))
            
            # 提取dropout
            dropout_match = re.search(r'dropout_ratio=([\d.]+)', content)
            if dropout_match:
                exp_info['dropout_ratio'] = float(dropout_match.group(1))
    
    return exp_info

def save_experiment_results(work_dir, config_file, experiment_name, config_json_file=None):
    """保存实验结果到规范的文件夹"""
    work_dir = Path(work_dir)
    config_file = Path(config_file)
    
    # 加载实验信息
    exp_info = load_experiment_config(config_file, config_json_file)
    
    # 构建规范化的文件夹名
    dataset = exp_info.get('dataset', 'ade20k')
    lr = exp_info.get('lr', 'lrN/A')
    embed_dim = exp_info.get('decoder_embed_dim', 'dimN/A')
    dropout = exp_info.get('dropout_ratio', 'dropN/A')
    
    # 生成文件夹名：数据集_实验名_参数_模型
    folder_name = f"{dataset}_{experiment_name}_lr{lr}_embed{embed_dim}_drop{dropout}_segformer_b1"
    # 保存到项目根目录的experiment_results目录
    project_root = Path(__file__).parent.parent.parent
    results_dir = project_root / 'experiment_results' / folder_name
    results_dir.mkdir(parents=True, exist_ok=True)
    
    print(f"\n{'='*80}")
    print(f"保存实验: {experiment_name}")
    print(f"数据集: {dataset}")
    print(f"学习率: {lr}")
    print(f"Decoder Embed Dim: {embed_dim}")
    print(f"Dropout: {dropout}")
    print(f"保存目录: {results_dir}")
    print(f"{'='*80}")
    
    # 1. 保存检查点
    checkpoint_dir = results_dir / 'checkpoints'
    checkpoint_dir.mkdir(exist_ok=True)
    
    checkpoints = list(work_dir.glob('*.pth'))
    if checkpoints:
        print(f"\n📦 保存检查点 ({len(checkpoints)} 个)...")
        for ckpt in checkpoints:
            if ckpt.is_file() and not ckpt.is_symlink():
                shutil.copy2(ckpt, checkpoint_dir / ckpt.name)
        print(f"✅ 检查点已保存到: {checkpoint_dir}")
    
    # 2. 保存训练日志和生成图表
    log_dir = results_dir / 'logs'
    log_dir.mkdir(exist_ok=True)
    
    training_log = work_dir / 'training.log'
    if training_log.exists():
        shutil.copy2(training_log, log_dir / 'training.log')
        print(f"✅ 训练日志已保存: {log_dir}/training.log")
        
        # 解析日志并生成图表
        print("\n📊 生成训练曲线（包含参数标记）...")
        data = parse_training_log(training_log)
        plot_training_curves(data, log_dir, exp_info)
        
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
    
    if config_file.exists():
        shutil.copy2(config_file, config_dir / config_file.name)
        print(f"✅ 配置文件已保存: {config_dir}")
    
    # 5. 生成实验摘要
    summary = {
        'experiment_name': experiment_name,
        'dataset': dataset,
        'work_dir': str(work_dir),
        'save_time': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        'parameters': {
            'learning_rate': exp_info.get('lr', 'N/A'),
            'decoder_embed_dim': exp_info.get('decoder_embed_dim', 'N/A'),
            'dropout_ratio': exp_info.get('dropout_ratio', 'N/A'),
        },
        'checkpoints': [c.name for c in checkpoints if c.is_file() and not c.is_symlink()],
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
    print(f"\n{'='*80}")
    print(f"✅ 实验 {experiment_name} 的所有结果已保存到: {results_dir}")
    print(f"{'='*80}\n")
    
    return results_dir

def main():
    """主函数 - 从experiments_config.json加载实验配置"""
    import sys
    # 获取项目根目录（experiment_management的父目录）
    project_root = Path(__file__).parent.parent.parent
    
    # 支持命令行参数指定配置文件
    if len(sys.argv) > 1:
        config_file = Path(sys.argv[1])
        if not config_file.is_absolute():
            config_file = project_root / config_file
    else:
        # 默认尝试COCO2017配置，如果不存在则使用ADE20K配置
        config_file = project_root / 'experiment_management' / 'configs' / 'coco2017_experiments_config.json'
        if not config_file.exists():
            config_file = project_root / 'experiment_management' / 'configs' / 'experiments_config.json'
    
    if not config_file.exists():
        print(f"❌ 找不到实验配置文件: {config_file}")
        print("请先创建实验配置文件")
        return
    
    with open(config_file) as f:
        experiments_config = json.load(f)
    
    dataset = experiments_config.get('dataset', 'ade20k')
    experiments = experiments_config.get('experiments', {})
    
    print(f"\n找到 {len(experiments)} 个实验 (数据集: {dataset}):")
    for exp_key, exp_data in experiments.items():
        print(f"  - {exp_key}: {exp_data.get('description', '')}")
    
    # 保存所有实验结果
    saved_experiments = []
    for exp_key, exp_data in experiments.items():
        exp_name = exp_data.get('name', exp_key)
        config_path = project_root / exp_data.get('config', '')
        work_dir = project_root / exp_data.get('work_dir', '')
        
        if not config_path.exists():
            print(f"\n⚠️  跳过实验 {exp_key}: 配置文件不存在 {config_path}")
            continue
        
        if not work_dir.exists():
            print(f"\n⚠️  跳过实验 {exp_key}: 工作目录不存在 {work_dir}")
            continue
        
        try:
            # 传递配置文件路径以便加载消融信息
            results_dir = save_experiment_results(work_dir, config_path, exp_name, config_file)
            saved_experiments.append(str(results_dir))
        except Exception as e:
            print(f"❌ 保存实验 {exp_key} 时出错: {e}")
            import traceback
            traceback.print_exc()
    
    # 生成总摘要
    if saved_experiments:
        summary_file = project_root / 'experiment_results' / f'{dataset}_all_experiments_summary.txt'
        summary_file.parent.mkdir(exist_ok=True)
        
        with open(summary_file, 'w') as f:
            f.write("="*80 + "\n")
            f.write(f"SegFormer {dataset.upper()} 所有实验结果汇总\n")
            f.write("="*80 + "\n")
            f.write(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n\n")
            
            for exp_dir in saved_experiments:
                exp_name = Path(exp_dir).name
                summary_json = Path(exp_dir) / 'experiment_summary.json'
                if summary_json.exists():
                    with open(summary_json) as sf:
                        exp_summary = json.load(sf)
                        f.write(f"\n实验: {exp_name}\n")
                        f.write(f"  数据集: {exp_summary.get('dataset', 'N/A')}\n")
                        f.write(f"  学习率: {exp_summary.get('parameters', {}).get('learning_rate', 'N/A')}\n")
                        f.write(f"  Decoder Embed Dim: {exp_summary.get('parameters', {}).get('decoder_embed_dim', 'N/A')}\n")
                        f.write(f"  Dropout: {exp_summary.get('parameters', {}).get('dropout_ratio', 'N/A')}\n")
                        f.write(f"  训练迭代: {exp_summary.get('training_iterations', 'N/A')}\n")
                        f.write(f"  最终损失: {exp_summary.get('final_loss', 'N/A'):.4f}\n" if exp_summary.get('final_loss') else "  最终损失: N/A\n")
                        f.write(f"  最终准确率: {exp_summary.get('final_accuracy', 'N/A'):.2f}%\n" if exp_summary.get('final_accuracy') else "  最终准确率: N/A\n")
                        if 'evaluation' in exp_summary and 'mIoU' in exp_summary['evaluation']:
                            f.write(f"  mIoU: {exp_summary['evaluation']['mIoU']:.4f}\n")
                        f.write(f"  结果目录: {exp_dir}\n")
        
        print(f"\n✅ 总摘要已保存: {summary_file}")

if __name__ == '__main__':
    main()

