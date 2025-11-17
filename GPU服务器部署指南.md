# SegFormer项目迁移到GPU服务器完整指南

## 🚀 项目传输到GPU服务器

### 方法1: 使用rsync传输（推荐）⭐

在**本地电脑**上运行（不是在SSH服务器上）：

```bash
# 进入本地SegFormer项目目录
cd /Users/zhaoyulong/experiment/evalution/SegFormer

# 传输整个项目到服务器
rsync -avz --progress SegFormer/ username@server_ip:/path/to/destination/

# 示例：
rsync -avz --progress SegFormer/ zhaoyulong@192.168.1.100:/home/zhaoyulong/SegFormer/
```

**参数说明**：
- `-a`: 归档模式，保持文件属性
- `-v`: 详细输出
- `-z`: 压缩传输
- `--progress`: 显示传输进度

### 方法2: 使用scp传输

```bash
# 传输整个目录
scp -r SegFormer/ username@server_ip:/path/to/destination/

# 示例：
scp -r SegFormer/ zhaoyulong@192.168.1.100:/home/zhaoyulong/
```

### 方法3: 使用tar压缩传输（适合大项目）

```bash
# 在本地压缩
cd /Users/zhaoyulong/experiment/evalution/SegFormer
tar -czf SegFormer.tar.gz SegFormer/

# 传输压缩包
scp SegFormer.tar.gz username@server_ip:/path/to/destination/

# 在服务器上解压
ssh username@server_ip
cd /path/to/destination/
tar -xzf SegFormer.tar.gz
```

---

## 🔧 GPU服务器环境配置

### 1. 检查GPU环境

```bash
# 检查CUDA版本
nvidia-smi

# 检查Python版本
python --version

# 检查conda环境
conda --version
```

### 2. 创建GPU专用环境

```bash
# 创建新的conda环境
conda create -n segformer_gpu python=3.8 -y
conda activate segformer_gpu

# 安装PyTorch GPU版本
conda install pytorch torchvision torchaudio pytorch-cuda=11.8 -c pytorch -c nvidia -y

# 验证GPU可用性
python -c "import torch; print(torch.cuda.is_available()); print(torch.cuda.device_count())"
```

### 3. 安装MMSegmentation依赖

```bash
# 安装mmcv-full
pip install mmcv-full -f https://download.openmmlab.com/mmcv/dist/cu118/torch1.13/index.html

# 安装其他依赖
pip install timm==0.4.12
pip install mmsegmentation
pip install opencv-python
pip install pillow
pip install matplotlib
pip install seaborn
pip install tensorboard
```

### 4. 安装项目

```bash
cd /path/to/SegFormer
pip install -e . --user
```

---

## ⚙️ GPU训练配置

### 1. 创建GPU训练配置文件

```bash
cd /path/to/SegFormer
cp local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py \
   local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py
```

编辑GPU配置文件：

```python
# local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py

_base_ = [
    '../../_base_/models/segformer.py',
    '../../_base_/datasets/ade20k_repeat.py',
    '../../_base_/schedules/schedule_160k_adamw.py'
]

# model settings
norm_cfg = dict(type='BN', requires_grad=True)
find_unused_parameters = True
model = dict(
    type='EncoderDecoder',
    pretrained='pretrained/mit_b1.pth',
    backbone=dict(
        type='mit_b1',
        style='pytorch'),
    decode_head=dict(
        type='SegFormerHead',
        in_channels=[64, 128, 320, 512],
        in_index=[0, 1, 2, 3],
        feature_strides=[4, 8, 16, 32],
        channels=128,
        dropout_ratio=0.1,
        num_classes=150,  # ADE20K标准版本150类
        norm_cfg=norm_cfg,
        align_corners=False,
        decoder_params=dict(embed_dim=256),
        loss_decode=dict(type='CrossEntropyLoss', use_sigmoid=False, loss_weight=1.0),
        ignore_index=255),
    train_cfg=dict(),
    test_cfg=dict(mode='whole'))

# optimizer
optimizer = dict(_delete_=True, type='AdamW', lr=0.00006, betas=(0.9, 0.999), weight_decay=0.01,
                 paramwise_cfg=dict(custom_keys={'pos_block': dict(decay_mult=0.),
                                                 'norm': dict(decay_mult=0.),
                                                 'head': dict(lr_mult=10.)
                                                 }))

lr_config = dict(_delete_=True, policy='poly',
                 warmup='linear',
                 warmup_iters=1500,
                 warmup_ratio=1e-6,
                 power=1.0, min_lr=0.0, by_epoch=False)

# GPU训练设置
data = dict(
    samples_per_gpu=2,  # GPU可以使用更大的batch size
    workers_per_gpu=4,  # 多进程数据加载
    train=dict(type='RepeatDataset', times=1, dataset=dict()),
    val=dict(type='RepeatDataset', times=1, dataset=dict()),
    test=dict(type='RepeatDataset', times=1, dataset=dict()))

# GPU设置
gpu_ids = [0]  # 使用第一块GPU
device = 'cuda'
dist_params = dict(backend='nccl')  # GPU分布式训练后端

# Runtime设置
checkpoint_config = dict(by_epoch=False, interval=4000)
log_config = dict(
    interval=50,
    hooks=[
        dict(type='TextLoggerHook', by_epoch=False),
        dict(type='TensorboardLoggerHook', by_epoch=False),
    ])

# 评估设置
evaluation = dict(interval=4000, metric='mIoU')

# 日志级别
log_level = 'INFO'
load_from = None
resume_from = None

# 随机种子
seed = 0
deterministic = False

runner = dict(type='IterBasedRunner', max_iters=160000)
workflow = [('train', 1)]

# 启用cudnn benchmark（GPU优化）
cudnn_benchmark = True

# 工作目录
work_dir = './work_dirs/segformer_b1_ade20k_gpu'
```

### 2. 创建GPU训练脚本

```bash
# 创建GPU训练脚本
cat > train_gpu.sh << 'EOF'
#!/bin/bash

# GPU训练脚本
set -e

# 激活环境
source ~/.bashrc
conda activate segformer_arm

# 设置CUDA设备
export CUDA_VISIBLE_DEVICES=0

# 训练参数
CONFIG="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py"
WORK_DIR="./work_dirs/segformer_b1_ade20k_gpu"

echo "======================================"
echo "🚀 SegFormer GPU训练开始"
echo "======================================"
echo "配置文件: ${CONFIG}"
echo "工作目录: ${WORK_DIR}"
echo "GPU设备: ${CUDA_VISIBLE_DEVICES}"
echo ""

# 开始训练
python tools/train.py \
  ${CONFIG} \
  --work-dir ${WORK_DIR} \
  --options \
    runner.max_iters=160000 \
    checkpoint_config.interval=4000 \
    evaluation.interval=4000 \
    data.samples_per_gpu=2 \
    data.workers_per_gpu=4

echo "======================================"
echo "✅ 训练完成！"
echo "======================================"
EOF

chmod +x train_gpu.sh
```

### 3. 创建GPU评估脚本

```bash
cat > evaluate_gpu.sh << 'EOF'
#!/bin/bash

# GPU评估脚本
set -e

# 激活环境
source ~/.bashrc
conda activate segformer_arm

# 设置CUDA设备
export CUDA_VISIBLE_DEVICES=0

# 评估参数
CONFIG="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py"
CHECKPOINT="work_dirs/segformer_b1_ade20k_gpu/latest.pth"
OUTPUT_DIR="work_dirs/segformer_b1_ade20k_gpu/evaluation_results"

echo "======================================"
echo "📊 SegFormer GPU模型评估"
echo "======================================"
echo "配置文件: ${CONFIG}"
echo "检查点: ${CHECKPOINT}"
echo "输出目录: ${OUTPUT_DIR}"
echo ""

# 创建输出目录
mkdir -p ${OUTPUT_DIR}

# 评估模型
python tools/test.py \
  ${CONFIG} \
  ${CHECKPOINT} \
  --eval mIoU \
  --eval-options "classwise=True" \
  2>&1 | tee ${OUTPUT_DIR}/metrics.txt

echo ""
echo "======================================"
echo "✅ 评估完成！"
echo "======================================"
echo "📊 结果保存在: ${OUTPUT_DIR}/metrics.txt"
EOF

chmod +x evaluate_gpu.sh
```

---

## 💻 在服务器上修改代码的方法

### 方法1: 使用vim/nano（命令行编辑器）

```bash
# 使用vim编辑
vim local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py

# 使用nano编辑（更简单）
nano local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py
```

**vim基本操作**：
- `i`: 进入插入模式
- `Esc`: 退出插入模式
- `:w`: 保存
- `:q`: 退出
- `:wq`: 保存并退出
- `:q!`: 不保存退出

### 方法2: 使用VS Code远程连接（推荐）⭐

1. **安装VS Code Remote-SSH插件**
2. **连接到服务器**：
   - 按 `Ctrl+Shift+P`
   - 输入 "Remote-SSH: Connect to Host"
   - 选择你的服务器

3. **在VS Code中编辑**：
   - 打开服务器上的项目文件夹
   - 像本地一样编辑代码
   - 支持语法高亮、自动补全等

### 方法3: 使用scp传输修改的文件

```bash
# 在本地修改文件后，传输到服务器
scp local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py \
    username@server_ip:/path/to/SegFormer/local_configs/segformer/B1/
```

### 方法4: 使用rsync同步修改

```bash
# 同步特定文件
rsync -avz local_configs/segformer/B1/segformer.b1.512x512.ade.160k.gpu.py \
    username@server_ip:/path/to/SegFormer/local_configs/segformer/B1/
```

---

## 🔍 常见问题和解决方案

### 1. CUDA版本不匹配

```bash
# 检查CUDA版本
nvcc --version
nvidia-smi

# 安装对应版本的PyTorch
# CUDA 11.8
conda install pytorch torchvision torchaudio pytorch-cuda=11.8 -c pytorch -c nvidia

# CUDA 12.1
conda install pytorch torchvision torchaudio pytorch-cuda=12.1 -c pytorch -c nvidia
```

### 2. 内存不足

```bash
# 减少batch size
data = dict(samples_per_gpu=1)  # 从2改为1

# 减少workers
data = dict(workers_per_gpu=2)  # 从4改为2
```

### 3. 多GPU训练

```bash
# 使用多GPU训练
python -m torch.distributed.launch --nproc_per_node=2 \
  tools/train.py config.py --launcher pytorch
```

### 4. 检查GPU使用情况

```bash
# 实时监控GPU使用
watch -n 1 nvidia-smi

# 检查进程
ps aux | grep python
```

---

## 📋 完整部署检查清单

### 传输阶段
- [ ] 使用rsync/scp传输项目到服务器
- [ ] 确认所有文件都传输成功
- [ ] 检查文件权限

### 环境配置
- [ ] 创建conda环境
- [ ] 安装PyTorch GPU版本
- [ ] 安装MMCV-full
- [ ] 安装其他依赖
- [ ] 验证CUDA可用性

### 训练配置
- [ ] 创建GPU配置文件
- [ ] 调整batch size和workers
- [ ] 设置正确的GPU设备
- [ ] 创建训练脚本

### 测试验证
- [ ] 运行小规模测试训练
- [ ] 检查GPU使用情况
- [ ] 验证模型保存正常

---

## 🚀 快速开始GPU训练

### 1. 传输项目（在本地运行）

```bash
cd /Users/zhaoyulong/experiment/evalution/SegFormer
rsync -avz --progress SegFormer/ username@server_ip:/home/username/SegFormer/
```

### 2. 在服务器上配置环境

```bash
# SSH连接到服务器
ssh username@server_ip

# 进入项目目录
cd /home/username/SegFormer

# 创建环境
conda create -n segformer_gpu python=3.8 -y
conda activate segformer_gpu

# 安装依赖
conda install pytorch torchvision torchaudio pytorch-cuda=11.8 -c pytorch -c nvidia -y
pip install mmcv-full -f https://download.openmmlab.com/mmcv/dist/cu118/torch1.13/index.html
pip install timm==0.4.12 mmsegmentation opencv-python pillow matplotlib seaborn tensorboard
pip install -e . --user
```

### 3. 开始GPU训练

```bash
# 运行训练脚本
./train_gpu.sh
```

---

## 📊 GPU vs CPU 性能对比

| 项目 | CPU (你的Mac) | GPU服务器 |
|------|---------------|-----------|
| 训练速度 | 8小时/16k次 | 1-2小时/16k次 |
| 评估速度 | 1-2小时 | 10-20分钟 |
| Batch Size | 1 | 2-8 |
| 完整160k训练 | 3-4天 | 6-8小时 |
| 内存使用 | 8GB | 16-32GB |

---

<div align="center">

**🎉 GPU服务器部署完成！**

现在你可以在GPU上快速训练和评估SegFormer模型了！

</div>

