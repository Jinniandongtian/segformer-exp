# mmcv-full安装失败解决方案

## 问题分析

### 问题1: mmcv-full编译失败（内存不足）

错误信息：
```
g++: fatal error: Killed signal terminated program cc1plus
compilation terminated.
```

**原因**：编译mmcv-full需要大量内存，系统内存不足导致编译进程被kill。

### 问题2: CUDA不可用

错误信息：
```
CUDA可用: False
```

**原因**：虽然安装了CUDA版本的PyTorch，但可能：
- CUDA驱动版本不匹配
- PyTorch与CUDA版本不兼容
- CUDA环境变量未正确设置

## 解决方案

### 方案1: 使用预编译的mmcv-full wheel（推荐）

预编译的wheel文件可以避免编译过程，节省时间和内存。

```bash
conda activate segformer

# 方法1: 使用官方预编译wheel（如果有）
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html

# 如果上面失败，尝试方法2: 使用较新的mmcv（不需要编译）
pip install mmcv==1.2.7
```

### 方案2: 安装较新版本的mmcv（避免编译）

```bash
conda activate segformer

# 卸载失败的mmcv-full
pip uninstall mmcv-full -y

# 安装mmcv（不需要编译CUDA扩展）
pip install mmcv==1.2.7

# 或者安装最新版本
pip install mmcv
```

### 方案3: 增加swap空间后重新编译

```bash
# 检查当前swap
free -h

# 创建2GB swap文件
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# 重新安装mmcv-full
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html
```

### 方案4: 修复CUDA可用性问题

```bash
conda activate segformer

# 1. 检查CUDA驱动
nvidia-smi

# 2. 检查CUDA版本
nvcc --version

# 3. 检查PyTorch CUDA支持
python -c "import torch; print(torch.cuda.is_available()); print(torch.version.cuda)"

# 4. 如果CUDA不可用，重新安装PyTorch
pip uninstall torch torchvision torchaudio -y
pip install torch==1.10.2+cu111 torchvision==0.11.3+cu111 torchaudio==0.10.2+cu111 --index-url https://download.pytorch.org/whl/cu111

# 5. 验证CUDA
python -c "import torch; print(f'CUDA可用: {torch.cuda.is_available()}'); print(f'CUDA版本: {torch.version.cuda}')"
```

## 一键修复脚本

创建一个修复脚本来自动解决这些问题：

```bash
#!/bin/bash
# mmcv-full和CUDA修复脚本

conda activate segformer

echo "步骤1: 检查CUDA环境..."
nvidia-smi
python -c "import torch; print(f'PyTorch CUDA可用: {torch.cuda.is_available()}'); print(f'PyTorch CUDA版本: {torch.version.cuda}')"

echo ""
echo "步骤2: 卸载失败的mmcv-full..."
pip uninstall mmcv-full mmcv -y 2>/dev/null || true

echo ""
echo "步骤3: 尝试安装预编译的mmcv-full..."
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html || {
    echo "预编译版本安装失败，尝试安装mmcv..."
    pip install mmcv==1.2.7
}

echo ""
echo "步骤4: 验证安装..."
python -c "import mmcv; print(f'✓ mmcv版本: {mmcv.__version__}')" 2>/dev/null || echo "✗ mmcv导入失败"
python -c "import timm; print(f'✓ timm版本: {timm.__version__}')" 2>/dev/null || echo "✗ timm导入失败"
python -c "import mmseg; print(f'✓ mmseg版本: {mmseg.__version__}')" 2>/dev/null || echo "✗ mmseg导入失败"
```

## 快速修复命令

```bash
# 激活环境
conda activate segformer

# 卸载失败的mmcv-full
pip uninstall mmcv-full mmcv -y

# 安装mmcv（不需要编译，但功能可能受限）
pip install mmcv==1.2.7

# 或者尝试安装预编译版本
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html

# 验证
python -c "import mmcv; print('mmcv安装成功')"
```

## 如果仍然失败

如果上述方法都失败，可以：

1. **使用CPU版本**（训练会很慢）：
   ```bash
   pip install mmcv==1.2.7
   ```

2. **跳过mmcv-full**，直接使用项目（某些功能可能不可用）：
   ```bash
   # 项目可能仍然可以运行，只是某些CUDA加速功能不可用
   ```

3. **检查系统资源**：
   ```bash
   # 检查内存
   free -h
   
   # 检查磁盘空间
   df -h
   ```

## 验证最终安装

```bash
conda activate segformer

# 检查所有包
python << EOF
try:
    import torch
    print(f"✓ PyTorch: {torch.__version__}")
    print(f"  CUDA可用: {torch.cuda.is_available()}")
except Exception as e:
    print(f"✗ PyTorch导入失败: {e}")

try:
    import mmcv
    print(f"✓ mmcv: {mmcv.__version__}")
except Exception as e:
    print(f"✗ mmcv导入失败: {e}")

try:
    import timm
    print(f"✓ timm: {timm.__version__}")
except Exception as e:
    print(f"✗ timm导入失败: {e}")

try:
    import mmseg
    print(f"✓ mmseg: {mmseg.__version__}")
except Exception as e:
    print(f"✗ mmseg导入失败: {e}")
EOF
```

