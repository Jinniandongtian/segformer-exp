#!/bin/bash
# 清理磁盘空间脚本

set -e

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd "$PROJECT_ROOT"

echo "=========================================="
echo "磁盘空间清理脚本"
echo "=========================================="
echo ""

# 显示清理前空间
echo "清理前磁盘使用情况:"
df -h /root/autodl-tmp | tail -1
echo ""

TOTAL_FREED=0

# 1. 删除已解压的zip文件
echo "1. 清理已解压的zip文件..."
cd data/cocostuff

if [ -d "images/train2017" ] && [ -f "train2017.zip" ]; then
    SIZE=$(du -h train2017.zip | cut -f1)
    echo "   删除 train2017.zip ($SIZE)..."
    rm -f train2017.zip
    echo "   ✓ 已删除 train2017.zip"
fi

if [ -d "images/val2017" ] && [ -f "val2017.zip" ]; then
    SIZE=$(du -h val2017.zip | cut -f1)
    echo "   删除 val2017.zip ($SIZE)..."
    rm -f val2017.zip
    echo "   ✓ 已删除 val2017.zip"
fi

if [ -d "annotations/annotations" ] && [ -f "annotations_trainval2017.zip" ]; then
    SIZE=$(du -h annotations_trainval2017.zip | cut -f1)
    echo "   删除 annotations_trainval2017.zip ($SIZE)..."
    rm -f annotations_trainval2017.zip
    echo "   ✓ 已删除 annotations_trainval2017.zip"
fi

# 检查stuff标注是否已解压
if [ -f "annotations/annotations/stuff_train2017.json" ] && [ -f "stuff_annotations_trainval2017.zip" ]; then
    SIZE=$(du -h stuff_annotations_trainval2017.zip | cut -f1)
    echo "   删除 stuff_annotations_trainval2017.zip ($SIZE)..."
    rm -f stuff_annotations_trainval2017.zip
    echo "   ✓ 已删除 stuff_annotations_trainval2017.zip"
fi

if [ -f "annotations/annotations/stuff_train2017_pixelmaps.zip" ] && [ -d "annotations/annotations/stuffthingmaps_train2017" ]; then
    SIZE=$(du -h annotations/annotations/stuff_train2017_pixelmaps.zip | cut -f1)
    echo "   删除 stuff_train2017_pixelmaps.zip ($SIZE)..."
    rm -f annotations/annotations/stuff_train2017_pixelmaps.zip
    echo "   ✓ 已删除 stuff_train2017_pixelmaps.zip"
fi

cd "$PROJECT_ROOT"
echo ""

# 2. 删除大的临时文件
echo "2. 清理临时文件..."
if [ -f "work_dirs/res.pkl" ]; then
    SIZE=$(du -h work_dirs/res.pkl | cut -f1)
    echo "   删除 work_dirs/res.pkl ($SIZE)..."
    rm -f work_dirs/res.pkl
    echo "   ✓ 已删除 work_dirs/res.pkl"
fi

# 删除其他临时文件
find work_dirs -name "*.pkl" -type f -size +100M -exec rm -f {} \; 2>/dev/null
find work_dirs -name "*.tmp" -type f -exec rm -f {} \; 2>/dev/null
find work_dirs -name "*.cache" -type f -exec rm -f {} \; 2>/dev/null
echo "   ✓ 已清理临时文件"
echo ""

# 3. 清理旧的检查点（只保留每个实验的最新检查点）
echo "3. 清理旧的检查点文件（保留最新）..."
for exp_dir in experiment_results/*/checkpoints; do
    if [ -d "$exp_dir" ]; then
        # 找到最新的检查点
        LATEST=$(ls -t "$exp_dir"/*.pth 2>/dev/null | head -1)
        if [ -n "$LATEST" ]; then
            COUNT=$(ls "$exp_dir"/*.pth 2>/dev/null | wc -l)
            if [ "$COUNT" -gt 1 ]; then
                echo "   清理 $exp_dir (保留最新检查点)..."
                # 删除除最新外的所有检查点
                for ckpt in "$exp_dir"/*.pth; do
                    if [ "$ckpt" != "$LATEST" ]; then
                        rm -f "$ckpt"
                    fi
                done
                echo "   ✓ 已清理，保留: $(basename $LATEST)"
            fi
        fi
    fi
done
echo ""

# 4. 清理工作目录中的旧检查点（保留latest.pth和iter_160000.pth）
echo "4. 清理工作目录中的旧检查点..."
for work_dir in work_dirs/*/; do
    if [ -d "$work_dir" ]; then
        # 保留latest.pth和iter_160000.pth，删除其他
        if [ -d "$work_dir" ]; then
            COUNT=$(find "$work_dir" -name "iter_*.pth" -type f | wc -l)
            if [ "$COUNT" -gt 1 ]; then
                echo "   清理 $work_dir (保留latest.pth和iter_160000.pth)..."
                find "$work_dir" -name "iter_*.pth" -type f ! -name "iter_160000.pth" -exec rm -f {} \; 2>/dev/null
                echo "   ✓ 已清理"
            fi
        fi
    fi
done
echo ""

# 5. 清理Python缓存
echo "5. 清理Python缓存..."
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
find . -type f -name "*.pyc" -delete 2>/dev/null || true
find . -type f -name "*.pyo" -delete 2>/dev/null || true
echo "   ✓ 已清理Python缓存"
echo ""

# 6. 清理日志文件（保留最近的）
echo "6. 清理旧的日志文件..."
find work_dirs -name "*.log" -type f -size +100M -exec ls -lh {} \; 2>/dev/null | head -5
find work_dirs -name "*.log.*" -type f -exec rm -f {} \; 2>/dev/null || true
echo "   ✓ 已清理旧日志文件"
echo ""

echo "=========================================="
echo "清理完成！"
echo "=========================================="
echo ""
echo "清理后磁盘使用情况:"
df -h /root/autodl-tmp | tail -1
echo ""

