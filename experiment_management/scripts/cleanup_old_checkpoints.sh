#!/bin/bash
# 清理旧的检查点，只保留最新N个
# 用法: ./cleanup_old_checkpoints.sh [keep_count]
# 默认保留最新3个检查点

cd "$(dirname "$0")/../../.."  # 切换到项目根目录

KEEP_COUNT=${1:-3}  # 默认保留3个

echo "=========================================="
echo "清理旧检查点"
echo "=========================================="
echo "保留最新 $KEEP_COUNT 个检查点"
echo ""

# 获取所有实验目录
EXPERIMENT_DIRS=$(find work_dirs -maxdepth 1 -type d -name "ade20k_*" 2>/dev/null)

TOTAL_FREED=0
TOTAL_DELETED=0

for work_dir in $EXPERIMENT_DIRS; do
    exp_name=$(basename "$work_dir")
    
    # 获取所有检查点
    checkpoints=($(ls -t "$work_dir"/iter_*.pth 2>/dev/null))
    
    if [ ${#checkpoints[@]} -eq 0 ]; then
        continue
    fi
    
    total=${#checkpoints[@]}
    
    if [ $total -le $KEEP_COUNT ]; then
        echo "✅ $exp_name: $total 个检查点（无需清理）"
        continue
    fi
    
    # 计算要删除的数量
    delete_count=$((total - KEEP_COUNT))
    
    echo "📦 $exp_name: $total 个检查点，删除 $delete_count 个..."
    
    # 获取要删除的检查点（保留最新的KEEP_COUNT个）
    deleted=0
    for ((i=$KEEP_COUNT; i<${#checkpoints[@]}; i++)); do
        ckpt="${checkpoints[$i]}"
        size=$(du -h "$ckpt" 2>/dev/null | cut -f1)
        rm -f "$ckpt"
        deleted=$((deleted + 1))
        echo "  删除: $(basename $ckpt) ($size)"
    done
    
    TOTAL_DELETED=$((TOTAL_DELETED + deleted))
    echo "  ✅ 已删除 $deleted 个检查点"
done

echo ""
echo "=========================================="
echo "✅ 清理完成"
echo "   删除检查点: $TOTAL_DELETED 个"
echo "=========================================="

# 显示当前磁盘使用情况
echo ""
df -h . | tail -1 | awk '{printf "磁盘使用: %s / %s (%s), 可用: %s\n", $3, $2, $5, $4}'

