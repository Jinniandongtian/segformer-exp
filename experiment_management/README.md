# SegFormer 实验管理系统

## 📁 文件夹结构

```
experiment_management/
├── configs/              # 实验配置文件
│   └── experiments_config.json
├── scripts/              # 核心实验脚本
│   ├── train_experiment.py          # 训练单个实验
│   ├── evaluate_experiment.py       # 评估单个实验
│   ├── run_all_experiments.py       # 批量运行所有实验
│   ├── save_experiment_results_enhanced.py  # 保存实验结果（增强版）
│   └── quick_start.sh                # 快速启动脚本
├── docs/                 # 文档文件
│   ├── README_完整实验系统.md       # 完整系统说明
│   ├── 实验操作指南.md              # 操作指南
│   ├── GPU利用率优化指南.md         # GPU优化指南
│   └── 训练结果保存指南.md          # 结果保存指南
└── tools/                # 工具脚本
    ├── apply_gpu_optimization.sh    # 应用GPU优化
    ├── gpu_optimization_guide.sh    # GPU优化指南脚本
    ├── resume_training_optimized.sh # 恢复优化训练
    └── save_results.sh              # 保存结果脚本
```

## 🚀 快速开始

### 1. 训练实验

```bash
cd /root/autodl-tmp/SegFormer-master
python experiment_management/scripts/train_experiment.py baseline
```

### 2. 评估实验

```bash
python experiment_management/scripts/evaluate_experiment.py baseline
```

### 3. 运行所有实验

```bash
python experiment_management/scripts/run_all_experiments.py
```

### 4. 使用快速启动脚本

```bash
bash experiment_management/scripts/quick_start.sh
```

### 5. 保存所有结果

```bash
python experiment_management/scripts/save_experiment_results_enhanced.py
```

## 📋 文件说明

### configs/ - 配置文件

- **experiments_config.json**: 所有实验的配置，包括参数、工作目录等

### scripts/ - 核心脚本

- **train_experiment.py**: 训练指定的实验
- **evaluate_experiment.py**: 评估指定的实验
- **run_all_experiments.py**: 批量运行所有实验（训练+评估）
- **save_experiment_results_enhanced.py**: 保存实验结果，包含图表标记
- **quick_start.sh**: 交互式快速启动脚本

### docs/ - 文档

- **README_完整实验系统.md**: 完整系统说明和使用方法
- **实验操作指南.md**: 详细的操作指南
- **GPU利用率优化指南.md**: GPU优化相关文档
- **训练结果保存指南.md**: 结果保存相关文档

### tools/ - 工具脚本

- **apply_gpu_optimization.sh**: 应用GPU优化配置
- **gpu_optimization_guide.sh**: GPU优化指南脚本
- **resume_training_optimized.sh**: 恢复优化后的训练
- **save_results.sh**: 保存结果的便捷脚本

## 📝 使用示例

### 示例1: 训练基准模型

```bash
cd /root/autodl-tmp/SegFormer-master
python experiment_management/scripts/train_experiment.py baseline
```

### 示例2: 运行所有实验

```bash
python experiment_management/scripts/run_all_experiments.py
```

### 示例3: 只评估已训练的模型

```bash
python experiment_management/scripts/run_all_experiments.py --eval-only
```

### 示例4: 保存所有实验结果

```bash
python experiment_management/scripts/save_experiment_results_enhanced.py
```

## 📊 实验结果

所有实验结果保存在项目根目录的 `experiment_results/` 文件夹中，文件夹命名格式：

```
experiment_results/
├── ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1/
├── ade20k_lr_exp1_lr0.0001_embed256_drop0.1_segformer_b1/
└── ...
```

每个实验文件夹包含：
- `checkpoints/` - 检查点文件
- `logs/` - 训练日志和图表（包含参数标记）
- `evaluation/` - 评估结果
- `configs/` - 配置文件
- `experiment_summary.json` - 实验摘要

## 🔗 相关链接

- 项目根目录: `/root/autodl-tmp/SegFormer-master`
- 模型配置: `local_configs/segformer/B1/`
- 实验结果: `experiment_results/`
- 工作目录: `work_dirs/`

