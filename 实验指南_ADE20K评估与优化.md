# SegFormer ADE20K数据集评估与优化实验指南

## 📋 实验概述

本指南将帮助您完成以下实验：
1. **基准模型评估**：训练并评估SegFormer-B1在ADE20K数据集上的基准表现
2. **超参数调整实验**：进行2组超参数优化实验
3. **关键组件消融实验**：进行2组关键组件消融实验

---

## 🎯 实验步骤

### 第一步：基准模型训练与评估

#### 1.1 准备基准配置文件

基准配置文件：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py`

#### 1.2 训练基准模型

```bash
# 进入项目目录
cd /root/autodl-tmp/SegFormer-master

# 单GPU训练
python tools/train.py local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
    --work-dir ./work_dirs/baseline_b1_ade20k

# 多GPU训练（如果有多个GPU）
./tools/dist_train.sh local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py 2
```

#### 1.3 评估基准模型

```bash
# 使用训练好的检查点进行评估
python tools/test.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
    ./work_dirs/baseline_b1_ade20k/latest.pth \
    --eval mIoU \
    --eval-options "classwise=True"
```

**记录基准结果**：
- mIoU (mean Intersection over Union)
- 各类别的IoU
- 训练时间
- 模型大小

---

### 第二步：超参数调整实验（2组）

#### 实验2.1：学习率优化

**目标**：测试不同学习率对模型性能的影响

**配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py`

**修改项**：
- 学习率：从 `0.00006` 调整为 `0.0001`（提高学习率）
- 其他参数保持不变

**训练命令**：
```bash
python tools/train.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py \
    --work-dir ./work_dirs/lr_exp1_b1_ade20k
```

**评估命令**：
```bash
python tools/test.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py \
    ./work_dirs/lr_exp1_b1_ade20k/latest.pth \
    --eval mIoU
```

#### 实验2.2：权重衰减优化

**目标**：测试不同权重衰减对模型泛化能力的影响

**配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py`

**修改项**：
- 权重衰减：从 `0.01` 调整为 `0.005`（降低正则化强度）
- 其他参数保持不变

**训练命令**：
```bash
python tools/train.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py \
    --work-dir ./work_dirs/wd_exp1_b1_ade20k
```

**评估命令**：
```bash
python tools/test.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py \
    ./work_dirs/wd_exp1_b1_ade20k/latest.pth \
    --eval mIoU
```

---

### 第三步：关键组件消融实验（2组）

#### 实验3.1：Decoder Embedding Dimension消融

**目标**：测试decoder embedding dimension对模型性能的影响

**配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py`

**修改项**：
- decoder_params.embed_dim：从 `256` 调整为 `128`（减小decoder维度）
- 其他参数保持不变

**训练命令**：
```bash
python tools/train.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py \
    --work-dir ./work_dirs/decoder_embed_exp1_b1_ade20k
```

**评估命令**：
```bash
python tools/test.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py \
    ./work_dirs/decoder_embed_exp1_b1_ade20k/latest.pth \
    --eval mIoU
```

#### 实验3.2：Dropout Ratio消融

**目标**：测试dropout比例对模型正则化的影响

**配置文件**：`local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py`

**修改项**：
- dropout_ratio：从 `0.1` 调整为 `0.2`（增加dropout强度）
- 其他参数保持不变

**训练命令**：
```bash
python tools/train.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py \
    --work-dir ./work_dirs/dropout_exp1_b1_ade20k
```

**评估命令**：
```bash
python tools/test.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py \
    ./work_dirs/dropout_exp1_b1_ade20k/latest.pth \
    --eval mIoU
```

---

## 📊 结果汇总与分析

### 实验结果记录表

创建结果汇总文件：`experiment_results.md`

| 实验编号 | 实验名称 | 关键参数 | mIoU | 训练时间 | 备注 |
|---------|---------|---------|------|---------|------|
| Baseline | 基准模型 | lr=0.00006, wd=0.01, embed_dim=256, dropout=0.1 | - | - | - |
| HP-1 | 学习率优化 | lr=0.0001, wd=0.01, embed_dim=256, dropout=0.1 | - | - | - |
| HP-2 | 权重衰减优化 | lr=0.00006, wd=0.005, embed_dim=256, dropout=0.1 | - | - | - |
| Ablation-1 | Decoder维度消融 | lr=0.00006, wd=0.01, embed_dim=128, dropout=0.1 | - | - | - |
| Ablation-2 | Dropout消融 | lr=0.00006, wd=0.01, embed_dim=256, dropout=0.2 | - | - | - |

### 结果分析要点

1. **性能对比**：比较各实验的mIoU值
2. **收敛速度**：比较训练时间和收敛曲线
3. **参数效率**：比较模型大小和性能的平衡
4. **最佳配置**：总结最优的超参数组合

---

## 🚀 快速执行脚本

### 一键训练脚本

创建 `run_all_experiments.sh` 脚本，自动执行所有实验（见下方脚本文件）

### 一键评估脚本

创建 `evaluate_all_experiments.sh` 脚本，自动评估所有训练好的模型（见下方脚本文件）

---

## 📝 注意事项

1. **数据准备**：确保ADE20K数据集已正确放置在 `data/ade/ADEChallengeData2016/` 目录下
2. **预训练权重**：确保预训练权重文件 `pretrained/mit_b1.pth` 存在
3. **GPU资源**：每个实验需要训练160k迭代，请确保有足够的GPU资源
4. **存储空间**：每个实验会生成checkpoint和日志文件，确保有足够的存储空间
5. **训练时间**：根据GPU性能，每个实验可能需要6-12小时

---

## 🔧 故障排除

### 常见问题

1. **CUDA内存不足**：
   - 减小 `samples_per_gpu`（batch size）
   - 减小 `workers_per_gpu`

2. **训练中断**：
   - 使用 `--resume-from` 参数恢复训练
   ```bash
   python tools/train.py config.py --resume-from ./work_dirs/xxx/iter_xxxxx.pth
   ```

3. **评估失败**：
   - 检查checkpoint路径是否正确
   - 确保配置文件与训练时一致

---

## 📚 参考资料

- SegFormer论文：https://arxiv.org/abs/2105.15203
- MMSegmentation文档：https://mmsegmentation.readthedocs.io/
- ADE20K数据集：https://groups.csail.mit.edu/vision/datasets/ADE20K/

