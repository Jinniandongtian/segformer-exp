# mmcv-full编译失败最终解决方案

## 问题分析

错误信息：
```
exit code: -9
g++: fatal error: Killed signal terminated program cc1plus
```

**原因**：编译mmcv-full需要大量内存，系统内存不足导致编译进程被系统kill。

## 解决方案

### 方案1: 增加swap空间（推荐）

```bash
conda activate segformer

# 检查当前swap
free -h

# 创建4GB swap文件
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# 验证swap
free -h

# 重新安装mmcv-full
pip uninstall mmcv-full mmcv -y
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir
```

### 方案2: 使用修复脚本（自动选择方案）

```bash
conda activate segformer
bash fix_mmcv_final.sh
```

### 方案3: 创建_ext stub模块（临时方案）

如果无法编译mmcv-full，可以创建一个stub模块让代码能够运行（某些功能可能受限）：

```bash
conda activate segformer

# 安装mmcv
pip uninstall mmcv-full mmcv -y
pip install mmcv==1.2.7

# 创建_ext stub
python << 'EOF'
import os
import mmcv

mmcv_path = os.path.dirname(mmcv.__file__)
ext_path = os.path.join(mmcv_path, '_ext')
os.makedirs(ext_path, exist_ok=True)

init_file = os.path.join(ext_path, '__init__.py')
with open(init_file, 'w') as f:
    f.write('''# Stub module for mmcv._ext
def load_ext(name, funcs):
    import warnings
    warnings.warn(f"mmcv._ext is not available, {name} functionality may be limited")
    return None

__all__ = ['load_ext']
''')
print("✓ 已创建mmcv._ext stub模块")
EOF
```

### 方案4: 修改代码避免使用_ext相关功能

检查哪些代码使用了`mmcv.ops`，看看是否可以修改或禁用：

```bash
# 检查哪些文件使用了mmcv.ops
grep -r "from mmcv.ops import" mmseg/
```

## 推荐操作流程

### 步骤1: 增加swap空间
```bash
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```

### 步骤2: 重新安装mmcv-full
```bash
conda activate segformer
pip uninstall mmcv-full mmcv -y
pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html --no-cache-dir
```

### 步骤3: 如果仍然失败，使用stub方案
```bash
# 安装mmcv
pip install mmcv==1.2.7

# 创建stub
python scripts/create_mmcv_ext_stub.py
```

## 创建stub脚本

创建一个专门的脚本来创建stub：

```bash
cat > scripts/create_mmcv_ext_stub.py << 'EOF'
import os
import mmcv

mmcv_path = os.path.dirname(mmcv.__file__)
ext_path = os.path.join(mmcv_path, '_ext')
os.makedirs(ext_path, exist_ok=True)

init_file = os.path.join(ext_path, '__init__.py')
with open(init_file, 'w') as f:
    f.write('''# Stub module for mmcv._ext
def load_ext(name, funcs):
    import warnings
    warnings.warn(f"mmcv._ext is not available, {name} functionality may be limited")
    return None

__all__ = ['load_ext']
''')
print("✓ 已创建mmcv._ext stub模块")
EOF
```

## 验证

```bash
python << 'EOF'
try:
    import mmcv
    print(f"✓ mmcv: {mmcv.__version__}")
    
    try:
        import mmcv._ext
        print("✓ mmcv._ext可用")
    except ImportError:
        print("⚠ mmcv._ext不可用（某些功能可能受限）")
        
    # 测试是否能导入mmseg
    import mmseg
    print("✓ mmseg可以导入")
except Exception as e:
    print(f"✗ 错误: {e}")
EOF
```

