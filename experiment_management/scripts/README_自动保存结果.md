# 自动保存实验结果指南

## 概述

当训练完成后，系统可以自动保存实验结果，生成与baseline实验相同格式的结果文件夹，包含：
- ✅ 检查点文件（checkpoints/）
- ✅ 训练日志和图表（logs/）
- ✅ 评估结果（evaluation/）
- ✅ 配置文件（configs/）
- ✅ 实验摘要（experiment_summary.json）

## 使用方法

### 方法1: 手动保存（训练完成后）

```bash
cd /root/autodl-tmp/SegFormer-master

# 保存单个实验
python experiment_management/scripts/save_single_experiment.py lr_exp1
python experiment_management/scripts/save_single_experiment.py lr_exp2

# 或者保存所有实验
python experiment_management/scripts/save_experiment_results_enhanced.py
```

### 方法2: 自动检查并保存

```bash
# 检查训练是否完成并自动保存
./experiment_management/scripts/auto_save_on_completion.sh lr_exp1 lr_exp2
```

这个脚本会：
- 检查训练是否达到160000迭代
- 如果完成且未保存，自动保存结果
- 如果未评估，自动运行评估

### 方法3: 持续监控（推荐）

```bash
# 后台运行监控脚本，每30分钟检查一次
nohup ./experiment_management/scripts/monitor_and_save.sh 1800 > /tmp/training_monitor.log 2>&1 &

# 或者自定义检查间隔（例如每10分钟）
nohup ./experiment_management/scripts/monitor_and_save.sh 600 > /tmp/training_monitor.log 2>&1 &
```

## 保存的内容

每个实验会生成如下结构的结果文件夹：

```
experiment_results/
└── ade20k_lr_experiment1_lr0.0001_embed256_drop0.1_segformer_b1/
    ├── checkpoints/          # 检查点文件
    │   ├── iter_160000.pth
    │   └── ...
    ├── configs/              # 配置文件
    │   └── segformer.b1.512x512.ade.160k.lr_exp1.py
    ├── evaluation/           # 评估结果
    │   ├── metrics.txt       # 详细评估指标
    │   └── metrics.json      # JSON格式指标
    ├── logs/                 # 训练日志和图表
    │   ├── training.log      # 训练日志
    │   ├── training_curves.png  # 训练曲线图
    │   └── training_data.json   # 训练数据JSON
    └── experiment_summary.json  # 实验摘要
```

## 训练曲线图

训练曲线图包含：
- 📊 损失曲线（Loss）
- 📊 准确率曲线（Accuracy）
- 📊 学习率曲线（Learning Rate）
- 📊 损失-准确率关系图

图表上会标注：
- 学习率（LR）
- Decoder Embed Dim
- Dropout Ratio
- 消融组件信息

## 检查训练是否完成

```bash
# 快速检查
tail -1 work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/training.log | grep -oP "Iter \[\K[0-9]+/[0-9]+"

# 检查检查点
ls -lh work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/iter_160000.pth
```

## 自动保存流程

1. **训练完成检测**：检查是否有 `iter_160000.pth` 检查点
2. **结果保存**：运行 `save_single_experiment.py` 保存结果
3. **模型评估**：如果未评估，自动运行评估
4. **结果验证**：检查结果文件夹是否完整

## 注意事项

1. **训练必须完成**：只有达到160000迭代才会自动保存
2. **磁盘空间**：确保有足够空间保存检查点（每个约158MB）
3. **评估时间**：评估可能需要一些时间，请耐心等待
4. **手动保存**：也可以随时手动运行保存脚本

## 示例

### 训练完成后手动保存

```bash
# 1. 检查训练是否完成
tail -1 work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/training.log

# 2. 如果完成（看到iter_160000），保存结果
source ~/miniconda3/etc/profile.d/conda.sh
conda activate segformer
python experiment_management/scripts/save_single_experiment.py lr_exp1

# 3. 评估模型（如果需要）
python experiment_management/scripts/evaluate_experiment.py lr_exp1
```

### 自动监控（推荐）

```bash
# 启动后台监控（每30分钟检查一次）
nohup ./experiment_management/scripts/monitor_and_save.sh 1800 > /tmp/training_monitor.log 2>&1 &

# 查看监控日志
tail -f /tmp/training_monitor.log
```

## 结果位置

所有结果保存在：
```
/root/autodl-tmp/SegFormer-master/experiment_results/
```

每个实验都有独立的文件夹，命名格式：
```
{dataset}_{experiment_name}_lr{lr}_embed{embed_dim}_drop{dropout}_segformer_b1
```

例如：
- `ade20k_lr_experiment1_lr0.0001_embed256_drop0.1_segformer_b1`
- `ade20k_lr_experiment2_lr3e-05_embed256_drop0.1_segformer_b1`

## 故障排除

### 如果保存失败

1. 检查训练是否真正完成：
```bash
ls work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/iter_*.pth | tail -1
```

2. 检查工作目录是否存在：
```bash
ls -ld work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1
```

3. 手动运行保存脚本查看详细错误：
```bash
python experiment_management/scripts/save_single_experiment.py lr_exp1
```

### 如果图表未生成

确保已安装matplotlib：
```bash
conda activate segformer
pip install matplotlib
```

## 总结

✅ **可以做到**：训练完成后会自动生成与baseline相同格式的实验结果文件夹

✅ **包含内容**：
- 检查点文件
- 训练日志和图表
- 评估结果
- 配置文件
- 实验摘要

✅ **使用方法**：
1. 手动运行保存脚本（训练完成后）
2. 自动检查并保存（定期检查）
3. 持续监控（推荐，后台运行）

