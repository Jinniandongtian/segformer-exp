#!/usr/bin/env python3
"""
生成完整的实验总结文档和实验报告
"""
import json
import os
from pathlib import Path
from datetime import datetime

def extract_metrics_from_txt(metrics_file):
    """从metrics.txt文件中提取评估指标"""
    metrics = {}
    if not os.path.exists(metrics_file):
        return metrics
    
    with open(metrics_file, 'r') as f:
        content = f.read()
        # 提取mIoU, mAcc, aAcc - 支持多种格式
        import re
        # 尝试匹配表格格式: | global | 1.28 | 3.58 | 19.72 |
        table_match = re.search(r'\|\s*global\s*\|\s*([\d.]+)\s*\|\s*([\d.]+)\s*\|\s*([\d.]+)\s*\|', content)
        if table_match:
            metrics['mIoU'] = float(table_match.group(1))
            metrics['mAcc'] = float(table_match.group(2))
            metrics['aAcc'] = float(table_match.group(3))
        else:
            # 备用：单独匹配
            miou_match = re.search(r'mIoU\s*[:\|]\s*([\d.]+)', content)
            macc_match = re.search(r'mAcc\s*[:\|]\s*([\d.]+)', content)
            aacc_match = re.search(r'aAcc\s*[:\|]\s*([\d.]+)', content)
            
            if miou_match:
                metrics['mIoU'] = float(miou_match.group(1))
            if macc_match:
                metrics['mAcc'] = float(macc_match.group(1))
            if aacc_match:
                metrics['aAcc'] = float(aacc_match.group(1))
    
    return metrics

def extract_experiment_info(exp_dir):
    """提取实验信息"""
    exp_dir = Path(exp_dir)
    summary_file = exp_dir / 'experiment_summary.json'
    eval_metrics_txt = exp_dir / 'evaluation' / 'metrics.txt'
    eval_metrics_json = exp_dir / 'evaluation' / 'metrics.json'
    
    info = {
        'name': exp_dir.name,
        'dir': str(exp_dir)
    }
    
    # 从summary.json读取基本信息
    if summary_file.exists():
        with open(summary_file) as f:
            summary = json.load(f)
            info.update({
                'experiment_name': summary.get('experiment_name', ''),
                'dataset': summary.get('dataset', 'unknown'),
                'save_time': summary.get('save_time', ''),
                'lr': summary.get('parameters', {}).get('learning_rate', 'N/A'),
                'embed_dim': summary.get('parameters', {}).get('decoder_embed_dim', 'N/A'),
                'dropout': summary.get('parameters', {}).get('dropout_ratio', 'N/A'),
                'iterations': summary.get('training_iterations', 'N/A'),
                'final_loss': summary.get('final_loss', 'N/A'),
                'final_accuracy': summary.get('final_accuracy', 'N/A'),
                'checkpoints': summary.get('checkpoints', [])
            })
    
    # 从metrics.txt读取评估指标（更可靠）
    metrics = extract_metrics_from_txt(eval_metrics_txt)
    if metrics:
        info.update(metrics)
    elif eval_metrics_json.exists():
        # 备用：从JSON读取
        with open(eval_metrics_json) as f:
            eval_data = json.load(f)
            if isinstance(eval_data, dict):
                info.update({
                    'mIoU': eval_data.get('mIoU', 'N/A'),
                    'mAcc': eval_data.get('mAcc', 'N/A'),
                    'aAcc': eval_data.get('aAcc', 'N/A'),
                })
    
    return info

def generate_summary_file(dataset_name, experiments, output_file):
    """生成总结文档"""
    with open(output_file, 'w', encoding='utf-8') as f:
        f.write("=" * 80 + "\n")
        f.write(f"SegFormer {dataset_name.upper()} 所有实验结果汇总\n")
        f.write("=" * 80 + "\n")
        f.write(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
        f.write("\n\n")
        
        # 按实验类型分组
        baseline_exps = [e for e in experiments if 'baseline' in e['name']]
        lr_exps = [e for e in experiments if 'lr_experiment' in e['name']]
        ablation_exps = [e for e in experiments if 'ablation_experiment' in e['name']]
        
        # 基准实验
        if baseline_exps:
            f.write("=" * 80 + "\n")
            f.write("基准实验 (Baseline)\n")
            f.write("=" * 80 + "\n")
            for exp in baseline_exps:
                f.write(f"\n实验: {exp['name']}\n")
                f.write(f"  数据集: {exp['dataset']}\n")
                f.write(f"  学习率: {exp['lr']}\n")
                f.write(f"  Decoder Embed Dim: {exp['embed_dim']}\n")
                f.write(f"  Dropout: {exp['dropout']}\n")
                f.write(f"  训练迭代: {exp['iterations']}\n")
                f.write(f"  最终损失: {exp['final_loss']}\n")
                f.write(f"  最终准确率: {exp['final_accuracy']}\n")
                f.write(f"  评估 mIoU: {exp.get('mIoU', 'N/A')}\n")
                f.write(f"  评估 mAcc: {exp.get('mAcc', 'N/A')}\n")
                f.write(f"  评估 aAcc: {exp.get('aAcc', 'N/A')}\n")
                f.write(f"  结果目录: {exp['dir']}\n")
        
        # 学习率实验
        if lr_exps:
            f.write("\n\n" + "=" * 80 + "\n")
            f.write("学习率调优实验 (Learning Rate Experiments)\n")
            f.write("=" * 80 + "\n")
            for exp in sorted(lr_exps, key=lambda x: x['lr']):
                f.write(f"\n实验: {exp['name']}\n")
                f.write(f"  数据集: {exp['dataset']}\n")
                f.write(f"  学习率: {exp['lr']}\n")
                f.write(f"  Decoder Embed Dim: {exp['embed_dim']}\n")
                f.write(f"  Dropout: {exp['dropout']}\n")
                f.write(f"  训练迭代: {exp['iterations']}\n")
                f.write(f"  最终损失: {exp['final_loss']}\n")
                f.write(f"  最终准确率: {exp['final_accuracy']}\n")
                f.write(f"  评估 mIoU: {exp.get('mIoU', 'N/A')}\n")
                f.write(f"  评估 mAcc: {exp.get('mAcc', 'N/A')}\n")
                f.write(f"  评估 aAcc: {exp.get('aAcc', 'N/A')}\n")
                f.write(f"  结果目录: {exp['dir']}\n")
        
        # 消融实验
        if ablation_exps:
            f.write("\n\n" + "=" * 80 + "\n")
            f.write("消融实验 (Ablation Studies)\n")
            f.write("=" * 80 + "\n")
            for exp in ablation_exps:
                f.write(f"\n实验: {exp['name']}\n")
                f.write(f"  数据集: {exp['dataset']}\n")
                f.write(f"  学习率: {exp['lr']}\n")
                f.write(f"  Decoder Embed Dim: {exp['embed_dim']}\n")
                f.write(f"  Dropout: {exp['dropout']}\n")
                f.write(f"  训练迭代: {exp['iterations']}\n")
                f.write(f"  最终损失: {exp['final_loss']}\n")
                f.write(f"  最终准确率: {exp['final_accuracy']}\n")
                f.write(f"  评估 mIoU: {exp.get('mIoU', 'N/A')}\n")
                f.write(f"  评估 mAcc: {exp.get('mAcc', 'N/A')}\n")
                f.write(f"  评估 aAcc: {exp.get('aAcc', 'N/A')}\n")
                f.write(f"  结果目录: {exp['dir']}\n")
        
        # 总结表格
        f.write("\n\n" + "=" * 80 + "\n")
        f.write("实验结果对比表\n")
        f.write("=" * 80 + "\n")
        f.write(f"{'实验名称':<50} {'学习率':<12} {'mIoU':<10} {'mAcc':<10} {'aAcc':<10}\n")
        f.write("-" * 80 + "\n")
        
        all_exps = baseline_exps + lr_exps + ablation_exps
        for exp in all_exps:
            name = exp['name'].replace(f"{exp['dataset']}_", "").replace("_segformer_b1", "")
            lr = str(exp['lr'])
            miou = str(exp.get('mIoU', 'N/A'))
            macc = str(exp.get('mAcc', 'N/A'))
            aacc = str(exp.get('aAcc', 'N/A'))
            f.write(f"{name:<50} {lr:<12} {miou:<10} {macc:<10} {aacc:<10}\n")

def generate_experiment_report(ade20k_exps, coco2017_exps, output_file):
    """生成完整的实验报告"""
    with open(output_file, 'w', encoding='utf-8') as f:
        f.write("=" * 80 + "\n")
        f.write("SegFormer 语义分割实验报告\n")
        f.write("=" * 80 + "\n")
        f.write(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
        f.write("\n\n")
        
        # 1. 实验概述
        f.write("1. 实验概述\n")
        f.write("-" * 80 + "\n")
        f.write("本报告总结了SegFormer模型在ADE20K和COCO2017数据集上的实验结果，包括：\n")
        f.write("- 基准模型评估\n")
        f.write("- 学习率调优实验（2组）\n")
        f.write("- 关键组件消融实验（2组）\n")
        f.write(f"总计完成 {len(ade20k_exps) + len(coco2017_exps)} 个实验。\n\n")
        
        # 2. ADE20K实验结果
        f.write("\n2. ADE20K数据集实验结果\n")
        f.write("-" * 80 + "\n")
        baseline_ade = [e for e in ade20k_exps if 'baseline' in e['name']][0] if any('baseline' in e['name'] for e in ade20k_exps) else None
        lr_ade = sorted([e for e in ade20k_exps if 'lr_experiment' in e['name']], key=lambda x: x['lr'])
        ablation_ade = [e for e in ade20k_exps if 'ablation_experiment' in e['name']]
        
        if baseline_ade:
            f.write(f"\n2.1 基准模型\n")
            f.write(f"  学习率: {baseline_ade['lr']}\n")
            f.write(f"  Decoder Embed Dim: {baseline_ade['embed_dim']}\n")
            f.write(f"  Dropout: {baseline_ade['dropout']}\n")
            f.write(f"  评估结果: mIoU={baseline_ade.get('mIoU', 'N/A')}, mAcc={baseline_ade.get('mAcc', 'N/A')}, aAcc={baseline_ade.get('aAcc', 'N/A')}\n")
        
        if lr_ade:
            f.write(f"\n2.2 学习率调优实验\n")
            for exp in lr_ade:
                f.write(f"  - LR={exp['lr']}: mIoU={exp.get('mIoU', 'N/A')}, mAcc={exp.get('mAcc', 'N/A')}\n")
        
        if ablation_ade:
            f.write(f"\n2.3 消融实验\n")
            for exp in ablation_ade:
                ablation_note = ""
                if exp['embed_dim'] == 128:
                    ablation_note = " (降低decoder embedding维度)"
                elif exp['dropout'] == 0.0:
                    ablation_note = " (移除dropout)"
                f.write(f"  - {exp['name']}{ablation_note}: mIoU={exp.get('mIoU', 'N/A')}, mAcc={exp.get('mAcc', 'N/A')}\n")
        
        # 3. COCO2017实验结果
        f.write("\n\n3. COCO2017数据集实验结果\n")
        f.write("-" * 80 + "\n")
        baseline_coco = [e for e in coco2017_exps if 'baseline' in e['name']][0] if any('baseline' in e['name'] for e in coco2017_exps) else None
        lr_coco = sorted([e for e in coco2017_exps if 'lr_experiment' in e['name']], key=lambda x: x['lr'])
        ablation_coco = [e for e in coco2017_exps if 'ablation_experiment' in e['name']]
        
        if baseline_coco:
            f.write(f"\n3.1 基准模型\n")
            f.write(f"  学习率: {baseline_coco['lr']}\n")
            f.write(f"  Decoder Embed Dim: {baseline_coco['embed_dim']}\n")
            f.write(f"  Dropout: {baseline_coco['dropout']}\n")
            f.write(f"  评估结果: mIoU={baseline_coco.get('mIoU', 'N/A')}, mAcc={baseline_coco.get('mAcc', 'N/A')}, aAcc={baseline_coco.get('aAcc', 'N/A')}\n")
        
        if lr_coco:
            f.write(f"\n3.2 学习率调优实验\n")
            for exp in lr_coco:
                f.write(f"  - LR={exp['lr']}: mIoU={exp.get('mIoU', 'N/A')}, mAcc={exp.get('mAcc', 'N/A')}\n")
        
        if ablation_coco:
            f.write(f"\n3.3 消融实验\n")
            for exp in ablation_coco:
                ablation_note = ""
                if exp['embed_dim'] == 128:
                    ablation_note = " (降低decoder embedding维度)"
                elif exp['dropout'] == 0.0:
                    ablation_note = " (移除dropout)"
                f.write(f"  - {exp['name']}{ablation_note}: mIoU={exp.get('mIoU', 'N/A')}, mAcc={exp.get('mAcc', 'N/A')}\n")
        
        # 4. 结果分析
        f.write("\n\n4. 结果分析\n")
        f.write("-" * 80 + "\n")
        
        # ADE20K最佳结果
        if ade20k_exps:
            best_ade = max([e for e in ade20k_exps if isinstance(e.get('mIoU'), (int, float))], 
                          key=lambda x: x.get('mIoU', 0), default=None)
            if best_ade:
                f.write(f"\n4.1 ADE20K数据集最佳结果\n")
                f.write(f"  实验: {best_ade['name']}\n")
                f.write(f"  mIoU: {best_ade.get('mIoU', 'N/A')}\n")
                f.write(f"  mAcc: {best_ade.get('mAcc', 'N/A')}\n")
        
        # COCO2017最佳结果
        if coco2017_exps:
            best_coco = max([e for e in coco2017_exps if isinstance(e.get('mIoU'), (int, float))], 
                           key=lambda x: x.get('mIoU', 0), default=None)
            if best_coco:
                f.write(f"\n4.2 COCO2017数据集最佳结果\n")
                f.write(f"  实验: {best_coco['name']}\n")
                f.write(f"  mIoU: {best_coco.get('mIoU', 'N/A')}\n")
                f.write(f"  mAcc: {best_coco.get('mAcc', 'N/A')}\n")
        
        # 5. 结论
        f.write("\n\n5. 结论\n")
        f.write("-" * 80 + "\n")
        f.write("通过本次实验，我们系统地评估了SegFormer模型在不同数据集上的表现，\n")
        f.write("并探索了学习率和关键组件对模型性能的影响。所有实验数据、结果和图表\n")
        f.write("均已保存在experiment_results目录中，可用于进一步分析和研究。\n")

def main():
    project_root = Path(__file__).parent.parent.parent
    results_dir = project_root / 'experiment_results'
    
    # 收集所有实验信息
    experiments = []
    for exp_dir in results_dir.iterdir():
        if exp_dir.is_dir() and not exp_dir.name.endswith('_summary.txt'):
            info = extract_experiment_info(exp_dir)
            experiments.append(info)
    
    # 按数据集分组
    ade20k_exps = [e for e in experiments if e.get('dataset') == 'ade20k']
    coco2017_exps = [e for e in experiments if e.get('dataset') == 'coco2017']
    
    # 生成总结文档
    if ade20k_exps:
        ade20k_summary = results_dir / 'ade20k_all_experiments_summary.txt'
        generate_summary_file('ADE20K', ade20k_exps, ade20k_summary)
        print(f"✅ 已生成: {ade20k_summary}")
    
    if coco2017_exps:
        coco2017_summary = results_dir / 'coco2017_all_experiments_summary.txt'
        generate_summary_file('COCO2017', coco2017_exps, coco2017_summary)
        print(f"✅ 已生成: {coco2017_summary}")
    
    # 生成实验报告
    report_file = results_dir / 'experiment_report.txt'
    generate_experiment_report(ade20k_exps, coco2017_exps, report_file)
    print(f"✅ 已生成: {report_file}")

if __name__ == '__main__':
    main()

