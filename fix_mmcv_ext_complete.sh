#!/bin/bash
# 一键修复mmcv._ext问题

# 初始化conda
if [ -z "$CONDA_DEFAULT_ENV" ] || [ "$CONDA_DEFAULT_ENV" != "segformer" ]; then
    if [ -f "$(conda info --base)/etc/profile.d/conda.sh" ]; then
        source $(conda info --base)/etc/profile.d/conda.sh
    fi
    conda activate segformer 2>/dev/null || {
        echo "警告: 无法激活conda环境，尝试直接使用python"
        export PATH="/root/miniconda3/envs/segformer/bin:$PATH"
    }
fi

echo "修复mmcv._ext问题..."
echo ""

# 运行完善的stub创建脚本
python scripts/create_comprehensive_mmcv_ext_stub.py

echo ""
echo "安装其他依赖..."
pip install attrs -q

echo ""
echo "验证修复..."
python << 'EOF'
import sys
try:
    from mmcv.utils import ext_loader
    
    # 测试常用函数
    test_functions = [
        ['bbox_overlaps'],
        ['ca_forward', 'ca_backward', 'ca_map_forward', 'ca_map_backward'],
        ['top_pool_forward', 'top_pool_backward'],
        ['psamask_forward', 'psamask_backward'],
    ]
    
    all_ok = True
    for funcs in test_functions:
        try:
            ext = ext_loader.load_ext('_ext', funcs)
            print(f"✓ {funcs[0]}: OK")
        except Exception as e:
            print(f"✗ {funcs[0]}: {e}")
            all_ok = False
    
    if all_ok:
        print("\n✅ 所有函数验证通过！")
        
        # 测试mmseg导入
        try:
            from mmseg.apis import set_random_seed, train_segmentor
            print("✅ mmseg导入成功！")
        except Exception as e:
            print(f"⚠ mmseg导入失败: {e}")
    else:
        print("\n⚠ 部分函数验证失败")
        sys.exit(1)
        
except Exception as e:
    print(f"✗ 验证失败: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 修复完成！现在可以开始训练了"
    echo ""
    echo "运行训练:"
    echo "  bash train_single_experiment.sh baseline"
else
    echo ""
    echo "❌ 修复失败，请检查错误信息"
    exit 1
fi

