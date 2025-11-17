# IPython缺失问题解决方案

## 问题描述

错误信息：
```
ModuleNotFoundError: No module named 'IPython'
```

**原因**：代码中使用了IPython用于调试，但未安装IPython包。

## 快速修复

### 方法1: 使用修复脚本（推荐）

```bash
cd /root/autodl-tmp/SegFormer-master
conda activate segformer
bash fix_ipython.sh
```

### 方法2: 手动安装

```bash
conda activate segformer
pip install ipython
```

## 验证安装

```bash
python -c "from IPython import embed; print('✓ IPython安装成功')"
```

## 一键修复所有问题

如果你想一次性修复所有安装问题（包括IPython）：

```bash
cd /root/autodl-tmp/SegFormer-master
conda activate segformer

# 修复mmcv和timm
bash quick_fix.sh

# 安装IPython
pip install ipython

# 验证所有包
python << 'EOF'
try:
    import mmcv
    print(f"✓ mmcv: {mmcv.__version__}")
except Exception as e:
    print(f"✗ mmcv: {e}")

try:
    import timm
    print(f"✓ timm: {timm.__version__}")
except Exception as e:
    print(f"✗ timm: {e}")

try:
    import mmseg
    print(f"✓ mmseg: {mmseg.__version__}")
except Exception as e:
    print(f"✗ mmseg: {e}")

try:
    from IPython import embed
    print("✓ IPython: 可以导入")
except Exception as e:
    print(f"✗ IPython: {e}")
EOF
```

## 完整依赖安装清单

确保以下依赖都已安装：

- ✅ PyTorch (已安装)
- ✅ torchvision (已安装)
- ✅ mmcv/mmcv-full (需要修复)
- ✅ timm (需要修复)
- ✅ IPython (需要安装)
- ✅ opencv-python
- ✅ pillow
- ✅ matplotlib
- ✅ numpy
- ✅ terminaltables
- ✅ seaborn
- ✅ tensorboard

## 修复后重新训练

```bash
conda activate segformer
bash train_single_experiment.sh baseline
```



