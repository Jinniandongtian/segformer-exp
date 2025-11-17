#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
实验结果汇总脚本
用于提取和分析所有实验的评估结果
"""

import os
import re
import json
from pathlib import Path
from datetime import datetime

# 实验配置
EXPERIMENTS = {
    "baseline": {
        "config": "local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py",
        "work_dir": "work_dirs/baseline_b1_ade20k",
        "description": "基准模型",
        "params": {
            "lr": 0.00006,
            "weight_decay": 0.01,
            "embed_dim": 256,
            "dropout": 0.1
        }
    },
    "lr_exp1": {
        "config": "local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py",
        "work_dir": "work_dirs/lr_exp1_b1_ade20k",
        "description": "学习率优化 (lr=0.0001)",
        "params": {
            "lr": 0.0001,
            "weight_decay": 0.01,
            "embed_dim": 256,
            "dropout": 0.1
        }
    },
    "wd_exp1": {
        "config": "local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py",
        "work_dir": "work_dirs/wd_exp1_b1_ade20k",
        "description": "权重衰减优化 (wd=0.005)",
        "params": {
            "lr": 0.00006,
            "weight_decay": 0.005,
            "embed_dim": 256,
            "dropout": 0.1
        }
    },
    "decoder_embed_exp1": {
        "config": "local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py",
        "work_dir": "work_dirs/decoder_embed_exp1_b1_ade20k",
        "description": "Decoder维度消融 (embed_dim=128)",
        "params": {
            "lr": 0.00006,
            "weight_decay": 0.01,
            "embed_dim": 128,
            "dropout": 0.1
        }
    },
    "dropout_exp1": {
        "config": "local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py",
        "work_dir": "work_dirs/dropout_exp1_b1_ade20k",
        "description": "Dropout消融 (dropout=0.2)",
        "params": {
            "lr": 0.00006,
            "weight_decay": 0.01,
            "embed_dim": 256,
            "dropout": 0.2
        }
    }
}


def extract_miou_from_log(log_file):
    """从日志文件中提取mIoU值"""
    if not os.path.exists(log_file):
        return None
    
    mious = []
    patterns = [
        r'mIoU\s*:\s*(\d+\.\d+)',
        r'mean IoU\s*:\s*(\d+\.\d+)',
        r'meanIoU\s*:\s*(\d+\.\d+)',
        r'mean_iu\s*:\s*(\d+\.\d+)',
    ]
    
    try:
        with open(log_file, 'r', encoding='utf-8') as f:
            content = f.read()
            for pattern in patterns:
                matches = re.findall(pattern, content, re.IGNORECASE)
                if matches:
                    mious.extend([float(m) for m in matches])
        
        # 返回最后一个mIoU值（通常是最终评估结果）
        return max(mious) if mious else None
    except Exception as e:
        print(f"Error reading {log_file}: {e}")
        return None


def get_checkpoint_size(work_dir):
    """获取检查点文件大小（MB）"""
    checkpoint_path = os.path.join(work_dir, "latest.pth")
    if os.path.exists(checkpoint_path):
        size_mb = os.path.getsize(checkpoint_path) / (1024 * 1024)
        return round(size_mb, 2)
    return None


def collect_results():
    """收集所有实验结果"""
    results = {}
    project_root = Path(__file__).parent.parent
    
    for exp_name, exp_info in EXPERIMENTS.items():
        work_dir = project_root / exp_info["work_dir"]
        eval_dir = work_dir / "evaluation"
        metrics_file = eval_dir / "metrics.txt"
        
        result = {
            "name": exp_name,
            "description": exp_info["description"],
            "params": exp_info["params"],
            "work_dir": str(work_dir),
            "config": exp_info["config"],
            "mIoU": None,
            "checkpoint_size_mb": None,
            "status": "not_trained"
        }
        
        # 检查是否已训练
        if (work_dir / "latest.pth").exists():
            result["status"] = "trained"
            result["checkpoint_size_mb"] = get_checkpoint_size(str(work_dir))
            
            # 提取mIoU
            if metrics_file.exists():
                result["mIoU"] = extract_miou_from_log(str(metrics_file))
                result["status"] = "evaluated"
        
        results[exp_name] = result
    
    return results


def generate_summary(results):
    """生成结果汇总报告"""
    report = []
    report.append("=" * 80)
    report.append("SegFormer ADE20K 实验结果汇总")
    report.append("=" * 80)
    report.append(f"生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    report.append("")
    
    # 表格头部
    report.append("-" * 80)
    report.append(f"{'实验名称':<20} {'状态':<15} {'mIoU':<10} {'参数':<30}")
    report.append("-" * 80)
    
    for exp_name, result in results.items():
        status = result["status"]
        miou = f"{result['mIoU']:.2f}" if result["mIoU"] else "N/A"
        params_str = f"lr={result['params']['lr']}, wd={result['params']['weight_decay']}"
        
        report.append(f"{result['description']:<20} {status:<15} {miou:<10} {params_str:<30}")
    
    report.append("-" * 80)
    report.append("")
    
    # 详细结果
    report.append("详细结果:")
    report.append("=" * 80)
    for exp_name, result in results.items():
        report.append(f"\n实验: {result['description']}")
        report.append(f"  配置文件: {result['config']}")
        report.append(f"  工作目录: {result['work_dir']}")
        report.append(f"  状态: {result['status']}")
        if result["mIoU"]:
            report.append(f"  mIoU: {result['mIoU']:.4f}")
        if result["checkpoint_size_mb"]:
            report.append(f"  模型大小: {result['checkpoint_size_mb']} MB")
        report.append(f"  参数配置:")
        for key, value in result["params"].items():
            report.append(f"    - {key}: {value}")
    
    # 最佳结果
    evaluated_results = [r for r in results.values() if r["mIoU"]]
    if evaluated_results:
        best_result = max(evaluated_results, key=lambda x: x["mIoU"])
        report.append("\n" + "=" * 80)
        report.append("最佳结果:")
        report.append("=" * 80)
        report.append(f"实验: {best_result['description']}")
        report.append(f"mIoU: {best_result['mIoU']:.4f}")
        report.append(f"参数配置: {best_result['params']}")
    
    return "\n".join(report)


def main():
    """主函数"""
    print("开始收集实验结果...")
    results = collect_results()
    
    # 生成报告
    report = generate_summary(results)
    
    # 保存报告
    project_root = Path(__file__).parent.parent
    results_dir = project_root / "experiment_results"
    results_dir.mkdir(exist_ok=True)
    
    report_file = results_dir / "results_summary.txt"
    with open(report_file, 'w', encoding='utf-8') as f:
        f.write(report)
    
    # 保存JSON格式结果
    json_file = results_dir / "results.json"
    with open(json_file, 'w', encoding='utf-8') as f:
        json.dump(results, f, indent=2, ensure_ascii=False)
    
    # 打印报告
    print("\n" + report)
    print(f"\n结果已保存到: {report_file}")
    print(f"JSON格式结果已保存到: {json_file}")


if __name__ == "__main__":
    main()

