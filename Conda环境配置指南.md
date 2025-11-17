# SegFormer Conda环境配置指南

## 📋 概述

本文档提供SegFormer项目的conda环境配置说明，参考[官方GitHub仓库](https://github.com/NVlabs/SegFormer)。

## 🚀 快速安装（推荐）

### 自动安装脚本

```bash
cd /root/autodl-tmp/SegFormer-master
bash setup_conda_env.sh
```

脚本会自动：
1. 检测CUDA版本
2. 创建conda环境（segformer）
3. 安装所有依赖

## 📝 手动安装步骤

### 步骤1: 创建conda环境

```bash
# 创建Python 3.8环境
conda create -n segformer python=3.8 -y

# 激活环境
conda activate segformer
```

### 步骤2: 安装PyTorch

根据你的CUDA版本选择对应的PyTorch版本：

#### CUDA 11.8+ (推荐)
```bash
pip install torch==2.0.0 torchvision==0.8.2 torchaudio==0.7.2 --index-url https://download.pytorch.org/whl/cu118
```

#### CUDA 11.7
```bash
pip install torch==1.13.0 torchvision==0.8.2 torchaudio==0.7.2 --index-url https://download.pytorch.org/whl/cu117
```

#### CUDA 11.1
```bash
pip install torch==1.10.0 torchvision==0.8.2 torchaudio==0.7.2 --index-url https://download.pytorch.org/whl/cu111
```

#### CUDA 10.1 (官方示例)
```bash
pip install torch==1.7.1 torchvision==0.8.2 torchaudio==0.7.2
```

#### CPU版本
```bash
pip install torch==1.7.1 torchvision==0.8.2 torchaudio==0.7.2
```

### 步骤3: 验证PyTorch安装

```bash
python -c "import torch; print(f'PyTorch版本: {torch.__version__}'); print(f'CUDA可用: {torch.cuda.is_available()}'); print(f'CUDA版本: {torch.version.cuda if torch.cuda.is_available() else \"N/A\"}')"
```

### 步骤4: 安装mmcv-full

根据你的PyTorch和CUDA版本选择：

#### PyTorch 2.0 + CUDA 11.8
```bash
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu118/torch2.0/index.html
```

#### PyTorch 1.13 + CUDA 11.7
```bash
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu117/torch1.13/index.html
```

#### PyTorch 1.10 + CUDA 11.1
```bash
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html
```

#### PyTorch 1.7 + CUDA 10.1 (官方示例)
```bash
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu101/torch1.7/index.html
```

#### CPU版本
```bash
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cpu/torch1.7/index.html
```

### 步骤5: 安装SegFormer特定依赖

```bash
# timm是SegFormer的必需依赖
pip install timm==0.3.2
```

### 步骤6: 安装其他依赖

```bash
# 基础依赖
pip install opencv-python==4.5.1.48
pip install pillow
pip install matplotlib
pip install numpy
pip install terminaltables

# 可选依赖（用于可视化和实验）
pip install seaborn
pip install tensorboard
```

### 步骤7: 安装项目本身

```bash
cd /root/autodl-tmp/SegFormer-master
pip install -e . --user
```

### 步骤8: 验证安装

```bash
# 验证MMSegmentation
python -c "import mmseg; print(f'MMSegmentation版本: {mmseg.__version__}')"

# 验证timm
python -c "import timm; print(f'timm版本: {timm.__version__}')"

# 验证PyTorch CUDA
python -c "import torch; assert torch.cuda.is_available(), 'CUDA不可用'; print('CUDA可用！')"
```

## 📦 完整安装命令（一键复制）

### 方案1: CUDA 11.8 + PyTorch 2.0（推荐）

```bash
conda create -n segformer python=3.8 -y
conda activate segformer
pip install --upgrade pip setuptools wheel
pip install torch==2.0.0 torchvision==0.8.2 torchaudio==0.7.2 --index-url https://download.pytorch.org/whl/cu118
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu118/torch2.0/index.html
pip install timm==0.3.2
pip install opencv-python==4.5.1.48 pillow matplotlib numpy terminaltables seaborn tensorboard
cd /root/autodl-tmp/SegFormer-master && pip install -e . --user
```

### 方案2: CUDA 10.1 + PyTorch 1.7（官方示例）

```bash
conda create -n segformer python=3.8 -y
conda activate segformer
pip install --upgrade pip setuptools wheel
pip install torch==1.7.1 torchvision==0.8.2 torchaudio==0.7.2
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu101/torch1.7/index.html
pip install timm==0.3.2
pip install opencv-python==4.5.1.48 pillow matplotlib numpy terminaltables seaborn tensorboard
cd /root/autodl-tmp/SegFormer-master && pip install -e . --user
```

## 🔍 常见问题

### Q1: mmcv-full安装失败

**问题**：可能是不匹配的CUDA/PyTorch版本

**解决方案**：
1. 检查CUDA版本：`nvcc --version` 或 `nvidia-smi`
2. 检查PyTorch CUDA版本：`python -c "import torch; print(torch.version.cuda)"`
3. 根据实际版本选择对应的mmcv-full安装命令

### Q2: timm版本冲突

**问题**：timm版本不匹配

**解决方案**：
```bash
pip uninstall timm -y
pip install timm==0.3.2
```

### Q3: 导入错误

**问题**：`ImportError: cannot import name 'xxx' from 'mmseg'`

**解决方案**：
```bash
# 重新安装项目
cd /root/autodl-tmp/SegFormer-master
pip uninstall mmsegmentation -y
pip install -e . --user
```

### Q4: CUDA不可用

**问题**：PyTorch无法检测到CUDA

**解决方案**：
1. 确认已安装GPU版本的PyTorch
2. 检查CUDA驱动：`nvidia-smi`
3. 检查PyTorch CUDA支持：`python -c "import torch; print(torch.cuda.is_available())"`
4. 如果仍不可用，重新安装匹配的PyTorch版本

## 📚 参考资源

- [SegFormer GitHub](https://github.com/NVlabs/SegFormer)
- [MMSegmentation文档](https://mmsegmentation.readthedocs.io/)
- [PyTorch安装指南](https://pytorch.org/get-started/locally/)
- [MMCV安装指南](https://mmcv.readthedocs.io/en/latest/get_started/installation.html)

## ✅ 安装检查清单

- [ ] conda环境已创建
- [ ] Python 3.8已安装
- [ ] PyTorch已安装且CUDA可用
- [ ] mmcv-full已安装
- [ ] timm==0.3.2已安装
- [ ] 项目已安装（pip install -e .）
- [ ] 所有导入测试通过

## 🎯 下一步

安装完成后，可以开始训练和评估：

```bash
# 激活环境
conda activate segformer

# 开始训练
bash train_single_experiment.sh baseline
```

---

**祝安装顺利！** 🎉

