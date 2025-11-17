# SegFormer ADE20K数据集评估与优化实验 - 完整操作指南

## 📖 目录

1. [实验概述](#实验概述)
2. [实验准备](#实验准备)
3. [实验执行](#实验执行)
4. [结果分析](#结果分析)
5. [常见问题](#常见问题)

---

## 🎯 实验概述

本实验包含以下内容：

### 1. 基准模型评估
- **目的**：评估SegFormer-B1在ADE20K数据集上的基准表现
- **配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py`

### 2. 超参数调整实验（2组）

#### 实验1：学习率优化
- **修改**：学习率从 `0.00006` → `0.0001`
- **配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py`

#### 实验2：权重衰减优化
- **修改**：权重衰减从 `0.01` → `0.005`
- **配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py`

### 3. 关键组件消融实验（2组）

#### 实验1：Decoder Embedding Dimension消融
- **修改**：embed_dim从 `256` → `128`
- **配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py`

#### 实验2：Dropout Ratio消融
- **修改**：dropout_ratio从 `0.1` → `0.2`
- **配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py`

---

## 🔧 实验准备

### 1. 环境检查

```bash
# 检查GPU
nvidia-smi

# 检查Python环境
python --version

# 检查CUDA
python -c "import torch; print(torch.cuda.is_available())"
```

### 2. 数据准备

确保ADE20K数据集在正确位置：
```bash
# 检查数据目录结构
ls -la data/ade/ADEChallengeData2016/
# 应该包含：
# - images/training/
# - images/validation/
# - annotations/training/
# - annotations/validation/
```

### 3. 预训练权重

确保预训练权重存在：
```bash
# 检查预训练权重
ls -la pretrained/mit_b1.pth
```

---

## 🚀 实验执行

### 方式一：一键执行所有实验（推荐）

#### 1. 训练所有实验
```bash
cd /root/autodl-tmp/SegFormer-master
./run_all_experiments.sh train
```

#### 2. 评估所有实验
```bash
./evaluate_all_experiments.sh
```

#### 3. 训练并评估所有实验
```bash
./run_all_experiments.sh all
```

### 方式二：单独执行每个实验

#### 训练单个实验
```bash
# 基准模型
./train_single_experiment.sh baseline

# 超参数实验1
./train_single_experiment.sh lr_exp1

# 超参数实验2
./train_single_experiment.sh wd_exp1

# 消融实验1
./train_single_experiment.sh decoder_embed_exp1

# 消融实验2
./train_single_experiment.sh dropout_exp1
```

#### 评估单个实验
```bash
./evaluate_single_experiment.sh baseline
```

### 方式三：手动执行

#### 训练命令
```bash
python tools/train.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
    --work-dir ./work_dirs/baseline_b1_ade20k
```

#### 评估命令
```bash
python tools/test.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
    ./work_dirs/baseline_b1_ade20k/latest.pth \
    --eval mIoU \
    --eval-options "classwise=True"
```

---

## 📊 结果分析

### 1. 查看训练日志
```bash
tail -f work_dirs/baseline_b1_ade20k/training.log
```

### 2. 查看评估结果
```bash
cat work_dirs/baseline_b1_ade20k/evaluation/metrics.txt
```

### 3. 生成结果汇总
```bash
# 自动生成汇总（如果已评估）
python scripts/collect_results.py

# 查看汇总结果
cat experiment_results/results_summary.txt
```

### 4. 结果对比表

| 实验 | 学习率 | 权重衰减 | Embed Dim | Dropout | mIoU | 训练时间 |
|------|--------|---------|-----------|---------|------|---------|
| Baseline | 0.00006 | 0.01 | 256 | 0.1 | - | - |
| LR Exp1 | 0.0001 | 0.01 | 256 | 0.1 | - | - |
| WD Exp1 | 0.00006 | 0.005 | 256 | 0.1 | - | - |
| Decoder Exp1 | 0.00006 | 0.01 | 128 | 0.1 | - | - |
| Dropout Exp1 | 0.00006 | 0.01 | 256 | 0.2 | - | - |

---

## ⚠️ 常见问题

### Q1: CUDA内存不足怎么办？

**解决方案**：
```bash
# 编辑配置文件，减小batch size
# 将 samples_per_gpu 从 2 改为 1
data = dict(samples_per_gpu=1)
```

### Q2: 训练中断如何恢复？

**解决方案**：
```bash
python tools/train.py config.py \
    --resume-from ./work_dirs/xxx/iter_xxxxx.pth
```

### Q3: 如何查看训练进度？

**解决方案**：
```bash
# 实时查看日志
tail -f work_dirs/baseline_b1_ade20k/training.log

# 或使用TensorBoard（如果配置了）
tensorboard --logdir work_dirs/
```

### Q4: 评估时找不到检查点？

**解决方案**：
```bash
# 检查检查点是否存在
ls -la work_dirs/baseline_b1_ade20k/

# 如果有其他迭代的检查点，可以指定
python tools/test.py config.py \
    work_dirs/baseline_b1_ade20k/iter_160000.pth \
    --eval mIoU
```

### Q5: 如何修改实验配置？

**解决方案**：
```bash
# 编辑对应的配置文件
vim local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py

# 或者复制基准配置创建新实验
cp local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
   local_configs/segformer/B1/segformer.b1.512x512.ade.160k.my_experiment.py
```

---

## 📁 文件结构

```
SegFormer-master/
├── local_configs/
│   └── segformer/
│       └── B1/
│           ├── segformer.b1.512x512.ade.160k.py          # 基准配置
│           ├── segformer.b1.512x512.ade.160k.lr_experiment1.py      # 学习率实验
│           ├── segformer.b1.512x512.ade.160k.wd_experiment1.py      # 权重衰减实验
│           ├── segformer.b1.512x512.ade.160k.decoder_embed_exp1.py # Decoder维度实验
│           └── segformer.b1.512x512.ade.160k.dropout_exp1.py        # Dropout实验
├── work_dirs/
│   ├── baseline_b1_ade20k/           # 基准模型结果
│   ├── lr_exp1_b1_ade20k/           # 学习率实验结果
│   ├── wd_exp1_b1_ade20k/           # 权重衰减实验结果
│   ├── decoder_embed_exp1_b1_ade20k/ # Decoder维度实验结果
│   └── dropout_exp1_b1_ade20k/      # Dropout实验结果
├── scripts/
│   └── collect_results.py           # 结果汇总脚本
├── experiment_results/              # 实验结果汇总
├── run_all_experiments.sh          # 一键执行脚本
├── evaluate_all_experiments.sh      # 一键评估脚本
├── train_single_experiment.sh       # 单实验训练脚本
├── evaluate_single_experiment.sh    # 单实验评估脚本
├── 实验指南_ADE20K评估与优化.md     # 详细实验指南
├── 快速操作指南.md                  # 快速操作指南
└── README.md                        # 本文件
```

---

## 🔗 相关文档

- [详细实验指南](./实验指南_ADE20K评估与优化.md)
- [快速操作指南](./快速操作指南.md)
- [GPU服务器部署指南](./GPU服务器部署指南.md)

---

## 📝 实验记录模板

### 实验记录表

| 日期 | 实验名称 | 配置参数 | mIoU | 训练时间 | 备注 |
|------|---------|---------|------|---------|------|
| - | Baseline | lr=0.00006, wd=0.01, embed_dim=256, dropout=0.1 | - | - | - |
| - | LR Exp1 | lr=0.0001, wd=0.01, embed_dim=256, dropout=0.1 | - | - | - |
| - | WD Exp1 | lr=0.00006, wd=0.005, embed_dim=256, dropout=0.1 | - | - | - |
| - | Decoder Exp1 | lr=0.00006, wd=0.01, embed_dim=128, dropout=0.1 | - | - | - |
| - | Dropout Exp1 | lr=0.00006, wd=0.01, embed_dim=256, dropout=0.2 | - | - | - |

---

## ✅ 检查清单

### 实验前检查
- [ ] GPU环境已配置
- [ ] ADE20K数据集已准备好
- [ ] 预训练权重已下载
- [ ] 所有配置文件已创建
- [ ] 脚本权限已设置（chmod +x）

### 实验中检查
- [ ] 训练正常进行（无错误）
- [ ] GPU使用率正常
- [ ] 检查点正常保存
- [ ] 评估正常完成

### 实验后检查
- [ ] 所有实验已完成训练
- [ ] 所有实验已完成评估
- [ ] 结果汇总已生成
- [ ] 实验数据已备份

---

## 📞 技术支持

如遇到问题，请检查：
1. 日志文件：`work_dirs/*/training.log`
2. 错误信息：查看终端输出
3. 配置文件：确认配置正确
4. 数据路径：确认数据存在

---

**祝实验顺利！** 🎉

