# 恢复训练指南 - 2 GPU配置

## 概述

升级到2个GPU后，可以从保存的检查点继续恢复两个实验的训练。

## 当前检查点状态

- **lr_exp1**: `iter_52000.pth` (52000/160000 迭代，约32.5%)
- **lr_exp2**: `iter_56000.pth` (56000/160000 迭代，约35%)

## 方案A：每个实验使用1个GPU（推荐）

这是最简单高效的方式，每个实验独立在各自的GPU上运行。

### 快速启动（自动）

```bash
cd /root/autodl-tmp/SegFormer-master
./experiment_management/scripts/resume_training_2gpu.sh
```

这将：
- 在 GPU 0 上运行 lr_exp1
- 在 GPU 1 上运行 lr_exp2
- 自动从最新检查点恢复

### 手动启动（分别运行）

```bash
# 终端1 - 运行 lr_exp1 在 GPU 0
cd /root/autodl-tmp/SegFormer-master
export CUDA_VISIBLE_DEVICES=0
source ~/miniconda3/etc/profile.d/conda.sh
conda activate segformer
python experiment_management/scripts/train_experiment.py lr_exp1

# 终端2 - 运行 lr_exp2 在 GPU 1
cd /root/autodl-tmp/SegFormer-master
export CUDA_VISIBLE_DEVICES=1
source ~/miniconda3/etc/profile.d/conda.sh
conda activate segformer
python experiment_management/scripts/train_experiment.py lr_exp2
```

### 后台运行

```bash
# lr_exp1 在 GPU 0
nohup bash -c "export CUDA_VISIBLE_DEVICES=0 && source ~/miniconda3/etc/profile.d/conda.sh && conda activate segformer && cd /root/autodl-tmp/SegFormer-master && python experiment_management/scripts/train_experiment.py lr_exp1" > /tmp/lr_exp1.log 2>&1 &

# lr_exp2 在 GPU 1
nohup bash -c "export CUDA_VISIBLE_DEVICES=1 && source ~/miniconda3/etc/profile.d/conda.sh && conda activate segformer && cd /root/autodl-tmp/SegFormer-master && python experiment_management/scripts/train_experiment.py lr_exp2" > /tmp/lr_exp2.log 2>&1 &
```

## 方案B：分布式训练（单个实验使用2个GPU）

如果需要让单个实验使用2个GPU进行分布式训练，需要修改训练脚本。

### 使用分布式训练脚本

```bash
cd /root/autodl-tmp/SegFormer-master

# 对于 lr_exp1
CONFIG="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_exp1.py"
WORK_DIR="work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1"
CHECKPOINT="$WORK_DIR/iter_52000.pth"

./tools/dist_train.sh $CONFIG 2 --work-dir $WORK_DIR --resume-from $CHECKPOINT
```

**注意**: 分布式训练需要修改配置文件中的batch_size等参数，可能需要调整学习率。

## 监控训练

### 查看训练状态

```bash
# 查看进程
ps aux | grep train_experiment

# 查看GPU使用
watch -n 1 nvidia-smi

# 查看训练日志
tail -f work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/training.log
tail -f work_dirs/ade20k_lr_exp2_lr0.00003_segformer_b1/training.log
```

### 查看训练进度

```bash
# lr_exp1 进度
tail -1 work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/training.log | grep -oP "Iter \[\K[0-9]+/[0-9]+"

# lr_exp2 进度
tail -1 work_dirs/ade20k_lr_exp2_lr0.00003_segformer_b1/training.log | grep -oP "Iter \[\K[0-9]+/[0-9]+"
```

## 检查点信息

### 检查点位置

- **lr_exp1**: `work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/iter_52000.pth`
- **lr_exp2**: `work_dirs/ade20k_lr_exp2_lr0.00003_segformer_b1/iter_56000.pth`

### 检查点格式

训练脚本会自动检测并使用最新的检查点（`iter_*.pth`）恢复训练。

## 故障排除

### 如果训练没有从检查点恢复

1. 检查检查点文件是否存在：
```bash
ls -lh work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/iter_*.pth
ls -lh work_dirs/ade20k_lr_exp2_lr0.00003_segformer_b1/iter_*.pth
```

2. 手动指定检查点：
```bash
python tools/train.py \
    local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_exp1.py \
    --work-dir work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1 \
    --resume-from work_dirs/ade20k_lr_exp1_lr0.0001_segformer_b1/iter_52000.pth
```

### 如果GPU显存不足

- 减少batch_size（在配置文件中）
- 使用更小的输入分辨率
- 只运行一个实验

## 推荐方案

**推荐使用方案A（每个实验使用1个GPU）**，因为：
1. ✅ 简单直接，无需修改配置
2. ✅ 两个实验可以并行运行，充分利用2个GPU
3. ✅ 训练速度更快（两个实验同时进行）
4. ✅ 互不干扰，一个实验失败不影响另一个
5. ✅ 可以独立监控每个实验的进度

## 注意事项

1. **确保检查点文件完整**: 检查点文件大小应该约为158MB
2. **磁盘空间**: 确保有足够空间保存新的检查点
3. **训练日志**: 训练日志会追加到现有文件，不会覆盖
4. **自动恢复**: `train_experiment.py` 脚本会自动检测并使用最新检查点


