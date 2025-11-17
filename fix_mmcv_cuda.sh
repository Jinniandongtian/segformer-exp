#!/bin/bash
# mmcv-full和CUDA修复脚本

# set -e  # 注释掉，允许错误处理

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}mmcv-full和CUDA修复脚本${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# 检查是否在conda环境中
if [ -z "$CONDA_DEFAULT_ENV" ]; then
    echo -e "${YELLOW}警告: 未检测到conda环境，尝试激活segformer...${NC}"
    source $(conda info --base)/etc/profile.d/conda.sh 2>/dev/null || true
    conda activate segformer 2>/dev/null || {
        echo -e "${RED}错误: 无法激活conda环境，请手动执行: conda activate segformer${NC}"
        exit 1
    }
fi

echo -e "${GREEN}步骤1: 检查CUDA环境...${NC}"
if command -v nvidia-smi &> /dev/null; then
    echo "GPU信息:"
    nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader | head -1
else
    echo -e "${YELLOW}警告: 未检测到nvidia-smi${NC}"
fi

echo ""
python -c "import torch; print(f'PyTorch版本: {torch.__version__}'); print(f'CUDA可用: {torch.cuda.is_available()}'); print(f'CUDA版本: {torch.version.cuda if torch.cuda.is_available() else \"N/A\"}')" 2>/dev/null || echo -e "${RED}✗ PyTorch导入失败${NC}"

echo ""
echo -e "${GREEN}步骤2: 卸载失败的mmcv-full...${NC}"
pip uninstall mmcv-full mmcv -y 2>/dev/null || echo -e "${YELLOW}没有找到mmcv-full或mmcv${NC}"

echo ""
echo -e "${GREEN}步骤3: 尝试安装mmcv/mmcv-full...${NC}"
echo -e "${YELLOW}方法1: 尝试安装预编译的mmcv-full...${NC}"

# 尝试安装预编译版本
if pip install mmcv-full==1.2.7 -f https://download.openmmlab.com/mmcv/dist/cu111/torch1.10/index.html > /tmp/mmcv_install.log 2>&1; then
    echo -e "${GREEN}✓ mmcv-full安装成功！${NC}"
else
    echo -e "${YELLOW}预编译版本安装失败（可能是内存不足），尝试安装mmcv（不需要编译）...${NC}"
    echo -e "${YELLOW}错误日志: ${NC}"
    tail -20 /tmp/mmcv_install.log 2>/dev/null || echo "无法读取日志"
    
    if pip install mmcv==1.2.7; then
        echo -e "${GREEN}✓ mmcv安装成功！${NC}"
        echo -e "${YELLOW}注意: mmcv可能缺少某些CUDA扩展功能，但基本功能可用${NC}"
    else
        echo -e "${RED}✗ mmcv安装也失败${NC}"
        echo -e "${YELLOW}尝试安装最新版本的mmcv...${NC}"
        pip install mmcv || {
            echo -e "${RED}所有mmcv安装方法都失败了${NC}"
            exit 1
        }
    fi
fi

echo ""
echo -e "${GREEN}步骤3.5: 修复timm兼容性问题...${NC}"
echo -e "${YELLOW}PyTorch 1.10+移除了torch._six，需要修复timm兼容性...${NC}"

# 卸载并重新安装timm
pip uninstall timm -y 2>/dev/null || true

# 安装兼容的timm版本或修复版本
if pip install timm==0.3.2; then
    echo -e "${GREEN}✓ timm安装成功${NC}"
else
    echo -e "${YELLOW}timm 0.3.2安装失败，尝试安装较新版本...${NC}"
    pip install "timm>=0.4.0" || {
        echo -e "${YELLOW}尝试修复torch._six兼容性...${NC}"
        python << 'FIXTIMM'
import sys
import os

# 尝试修复torch._six兼容性
try:
    import torch
    torch_path = os.path.dirname(torch.__file__)
    six_file = os.path.join(torch_path, '_six.py')
    
    if os.path.exists(six_file):
        with open(six_file, 'r') as f:
            content = f.read()
        
        if 'container_abcs' not in content:
            # 添加container_abcs到torch._six
            fix_code = '''
try:
    from collections.abc import Iterable, Mapping, Sequence
except ImportError:
    from collections import Iterable, Mapping, Sequence

container_abcs = (Iterable, Mapping, Sequence)
'''
            with open(six_file, 'a') as f:
                f.write(fix_code)
            print("已修复torch._six兼容性")
        else:
            print("torch._six已包含container_abcs")
    else:
        print("未找到torch._six.py文件")
except Exception as e:
    print(f"修复失败: {e}")
FIXTIMM
        # 重新安装timm
        pip install timm==0.3.2
    fi
fi

echo ""
echo -e "${GREEN}步骤4: 验证安装...${NC}"
python << 'PYEOF'
import sys
errors = []

try:
    import mmcv
    print(f"✓ mmcv版本: {mmcv.__version__}")
except Exception as e:
    errors.append(f"mmcv导入失败: {e}")

try:
    import timm
    print(f"✓ timm版本: {timm.__version__}")
except Exception as e:
    errors.append(f"timm导入失败: {e}")

try:
    import mmseg
    print(f"✓ mmseg版本: {mmseg.__version__}")
except Exception as e:
    errors.append(f"mmseg导入失败: {e}")

try:
    import torch
    print(f"✓ PyTorch版本: {torch.__version__}")
    print(f"  CUDA可用: {torch.cuda.is_available()}")
    if torch.cuda.is_available():
        print(f"  CUDA版本: {torch.version.cuda}")
        print(f"  GPU数量: {torch.cuda.device_count()}")
except Exception as e:
    errors.append(f"PyTorch导入失败: {e}")

if errors:
    print("\n⚠ 以下包导入失败:")
    for err in errors:
        print(f"  - {err}")
    sys.exit(1)
else:
    print("\n✅ 所有包安装成功！")
PYEOF

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}修复完成！${NC}"
echo -e "${GREEN}========================================${NC}"

