#!/bin/bash
# 检查COCO2017下载进度

DATA_DIR="/root/autodl-tmp/SegFormer-master/data/cocostuff"
cd "$DATA_DIR"

echo "=========================================="
echo "COCO2017数据集下载进度检查"
echo "=========================================="
echo ""

# 检查文件大小
echo "📦 已下载文件："
ls -lh *.zip 2>/dev/null | awk '{printf "  %-40s %10s\n", $9, $5}'

echo ""
echo "📊 文件完整性检查："

# train2017.zip (应该约18GB)
if [ -f "train2017.zip" ]; then
    SIZE=$(du -h train2017.zip | cut -f1)
    echo "  train2017.zip: $SIZE (目标: ~18GB)"
    if unzip -t train2017.zip >/dev/null 2>&1; then
        echo "    ✓ 文件完整，可以解压"
    else
        echo "    ⚠ 文件可能还在下载中或损坏"
    fi
fi

# val2017.zip (应该约778MB)
if [ -f "val2017.zip" ]; then
    SIZE=$(du -h val2017.zip | cut -f1)
    echo "  val2017.zip: $SIZE (目标: ~778MB)"
    if unzip -t val2017.zip >/dev/null 2>&1; then
        echo "    ✓ 文件完整"
    else
        echo "    ⚠ 文件可能损坏"
    fi
fi

# annotations_trainval2017.zip (应该约241MB)
if [ -f "annotations_trainval2017.zip" ]; then
    SIZE=$(du -h annotations_trainval2017.zip | cut -f1)
    echo "  annotations_trainval2017.zip: $SIZE (目标: ~241MB)"
    if unzip -t annotations_trainval2017.zip >/dev/null 2>&1; then
        echo "    ✓ 文件完整"
    else
        echo "    ⚠ 文件可能损坏"
    fi
fi

echo ""
echo "📁 已解压目录："
if [ -d "images/train2017" ]; then
    COUNT=$(find images/train2017 -name "*.jpg" 2>/dev/null | wc -l)
    echo "  images/train2017: $COUNT 张图像"
else
    echo "  images/train2017: 未解压"
fi

if [ -d "images/val2017" ]; then
    COUNT=$(find images/val2017 -name "*.jpg" 2>/dev/null | wc -l)
    echo "  images/val2017: $COUNT 张图像"
else
    echo "  images/val2017: 未解压"
fi

if [ -d "annotations/annotations" ]; then
    echo "  annotations/annotations: 已解压"
else
    echo "  annotations/annotations: 未解压"
fi

echo ""
echo "=========================================="

