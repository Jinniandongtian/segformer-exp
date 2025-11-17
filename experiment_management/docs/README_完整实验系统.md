# SegFormer ADE20K 完整实验系统

## 📋 系统概述

这是一个完整的实验管理系统，用于：
1. 训练SegFormer基准模型
2. 进行超参数调整实验（2组学习率实验）
3. 进行消融实验（2组Decoder维度实验 + 2组Dropout实验）
4. 自动保存所有实验结果、数据和图表
5. 在图表上标记学习率和消融组件信息
6. 使用规范的文件夹命名（便于在不同数据集间比较）

## 🎯 实验列表

### 基准实验
- **baseline**: lr=0.00006, embed_dim=256, dropout=0.1

### 超参数调整实验（2组）
1. **lr_exp1**: lr=0.0001（其他参数同baseline）
2. **lr_exp2**: lr=0.00003（其他参数同baseline）

### 消融实验（4组）
1. **decoder_embed_exp1**: embed_dim=128（其他参数同baseline）
2. **decoder_embed_exp2**: embed_dim=512（其他参数同baseline）
3. **dropout_exp1**: dropout=0.2（其他参数同baseline）
4. **dropout_exp2**: dropout=0.05（其他参数同baseline）

## 🚀 快速开始

### 方法1: 使用快速启动脚本（推荐）

```bash
cd /root/autodl-tmp/SegFormer-master
bash quick_start.sh
```

### 方法2: 直接使用Python脚本

#### 训练单个实验
```bash
python scripts/train_experiment.py baseline
```

#### 评估单个实验
```bash
python scripts/evaluate_experiment.py baseline
```

#### 运行所有实验
```bash
python scripts/run_all_experiments.py
```

#### 保存所有结果
```bash
python scripts/save_experiment_results_enhanced.py
```

## 📁 结果保存结构

所有结果保存在 `experiment_results/` 目录，文件夹命名格式：

```
数据集_实验名_学习率_embed维度_dropout_模型

例如：
ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1/
ade20k_lr_exp1_lr0.0001_embed256_drop0.1_segformer_b1/
ade20k_decoder_embed_exp1_lr0.00006_embed128_drop0.1_segformer_b1/
```

### 每个实验文件夹包含：

```
ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1/
├── checkpoints/          # 所有检查点文件
│   ├── iter_4000.pth
│   ├── iter_8000.pth
│   └── ...
├── logs/                 # 训练日志和图表
│   ├── training.log      # 完整训练日志
│   ├── training_data.json # 结构化训练数据
│   └── training_curves.png # 训练曲线（已标记参数）⭐
├── evaluation/           # 评估结果
│   ├── metrics.txt       # 评估指标文本
│   └── metrics.json      # 评估指标JSON
├── configs/              # 配置文件
│   └── segformer.b1.512x512.ade.160k.py
└── experiment_summary.json # 实验摘要
```

## 📊 图表说明

每个实验的 `training_curves.png` 包含：

1. **总标题**: 
   - Dataset: ade20k
   - Experiment: baseline
   - LR: 0.00006
   - Decoder Embed Dim: 256
   - Dropout: 0.1

2. **4个子图**:
   - 训练损失曲线（标记框显示LR、Embed Dim、Dropout）
   - 训练准确率曲线（标记框显示LR、Embed Dim、Dropout）
   - 学习率调度曲线（标记框显示初始LR）
   - 损失vs准确率散点图（标记框显示LR、Embed Dim、Dropout）

3. **标记信息**: 每个子图都有参数标记框，清晰显示实验配置

## 📝 配置文件

### 实验配置 (`experiments_config.json`)

定义了所有实验的参数：
- 数据集名称
- 模型名称
- 每个实验的详细参数
- 工作目录（规范化命名）

### 模型配置文件

位于 `local_configs/segformer/B1/`:
- `segformer.b1.512x512.ade.160k.py` - 基准配置
- `segformer.b1.512x512.ade.160k.lr_exp1.py` - 学习率实验1
- `segformer.b1.512x512.ade.160k.lr_exp2.py` - 学习率实验2
- `segformer.b1.512x512.ade.160k.decoder_embed_exp1.py` - Decoder维度实验1
- `segformer.b1.512x512.ade.160k.decoder_embed_exp2.py` - Decoder维度实验2
- `segformer.b1.512x512.ade.160k.dropout_exp1.py` - Dropout实验1
- `segformer.b1.512x512.ade.160k.dropout_exp2.py` - Dropout实验2

## 🔄 实验流程

### 推荐流程

1. **训练基准模型**
   ```bash
   python scripts/train_experiment.py baseline
   ```

2. **训练超参数调整实验**
   ```bash
   python scripts/train_experiment.py lr_exp1
   python scripts/train_experiment.py lr_exp2
   ```

3. **训练消融实验**
   ```bash
   python scripts/train_experiment.py decoder_embed_exp1
   python scripts/train_experiment.py decoder_embed_exp2
   python scripts/train_experiment.py dropout_exp1
   python scripts/train_experiment.py dropout_exp2
   ```

4. **评估所有实验**
   ```bash
   python scripts/run_all_experiments.py --eval-only
   ```

5. **保存所有结果**
   ```bash
   python scripts/save_experiment_results_enhanced.py
   ```

### 自动化流程

```bash
# 一次性运行所有实验（训练+评估+保存）
python scripts/run_all_experiments.py
```

## 📈 查看结果

### 查看单个实验摘要

```bash
cat experiment_results/ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1/experiment_summary.json | python -m json.tool
```

### 查看所有实验汇总

```bash
cat experiment_results/ade20k_all_experiments_summary.txt
```

### 查看训练曲线

```bash
# 基准实验的训练曲线
ls experiment_results/ade20k_baseline_lr0.00006_embed256_drop0.1_segformer_b1/logs/training_curves.png
```

## 🎯 关键特性

1. **规范化命名**: 所有文件夹名称包含数据集、实验类型、参数和模型信息
2. **参数标记**: 所有图表都标记了学习率和消融组件
3. **独立保存**: 每个实验的结果保存在独立文件夹中
4. **便于比较**: 文件夹命名一致，便于在不同数据集间比较
5. **完整记录**: 保存检查点、日志、评估结果、配置文件和摘要

## 🔧 在其他数据集上使用

1. 修改 `experiments_config.json` 中的 `dataset` 字段
2. 修改各实验的 `work_dir` 路径（会自动使用新的数据集名称）
3. 修改配置文件中的数据集路径
4. 运行实验即可，结果会自动保存到对应数据集的文件夹中

## 📚 相关文档

- `实验操作指南.md` - 详细操作说明
- `experiments_config.json` - 实验配置
- `scripts/` - 所有脚本文件

