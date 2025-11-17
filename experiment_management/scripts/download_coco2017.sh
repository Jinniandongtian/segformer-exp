#!/bin/bash
# 下载COCO2017数据集脚本

set -e

DATA_DIR="/root/autodl-tmp/SegFormer-master/data/cocostuff"
cd "$DATA_DIR"

echo "=========================================="
echo "COCO2017数据集下载脚本"
echo "=========================================="
echo ""

# COCO2017下载链接
TRAIN_IMAGES_URL="http://images.cocodataset.org/zips/train2017.zip"
VAL_IMAGES_URL="http://images.cocodataset.org/zips/val2017.zip"
TRAINVAL_ANNOTATIONS_URL="http://images.cocodataset.org/annotations/annotations_trainval2017.zip"
# COCO Stuff标注下载链接（多个备选）
STUFF_ANNOTATIONS_URLS=(
    "https://github.com/nightrome/cocostuff10k/raw/master/stuffthingmaps_trainval2017.zip"
    "http://calvin.inf.ethz.ch/wp-content/uploads/data/cocostuffdataset/stuffthingmaps_trainval2017.zip"
)
STUFF_ANNOTATIONS_URL="${STUFF_ANNOTATIONS_URLS[0]}"

# 创建必要的目录
mkdir -p images annotations

echo "📥 下载train2017图像 (19GB)..."
if [ ! -f "train2017.zip" ]; then
    wget --progress=bar:force:noscroll --show-progress "$TRAIN_IMAGES_URL" -O train2017.zip
else
    echo "   ✓ train2017.zip 已存在，跳过下载"
fi

echo ""
echo "📥 下载val2017图像 (1GB)..."
if [ ! -f "val2017.zip" ]; then
    wget --progress=bar:force:noscroll --show-progress "$VAL_IMAGES_URL" -O val2017.zip
else
    echo "   ✓ val2017.zip 已存在，跳过下载"
fi

echo ""
echo "📥 下载annotations_trainval2017 (241MB)..."
if [ ! -f "annotations_trainval2017.zip" ]; then
    wget --progress=bar:force:noscroll --show-progress "$TRAINVAL_ANNOTATIONS_URL" -O annotations_trainval2017.zip
else
    echo "   ✓ annotations_trainval2017.zip 已存在，跳过下载"
fi

echo ""
echo "📥 下载COCO Stuff标注 (401MB)..."
if [ ! -f "stuffthingmaps_trainval2017.zip" ]; then
    wget --progress=bar:force:noscroll --show-progress "$STUFF_ANNOTATIONS_URL" -O stuffthingmaps_trainval2017.zip
else
    echo "   ✓ stuffthingmaps_trainval2017.zip 已存在，跳过下载"
fi

echo ""
echo "=========================================="
echo "开始解压文件..."
echo "=========================================="

# 解压训练图像
if [ -f "train2017.zip" ] && [ ! -d "images/train2017" ]; then
    echo "📦 解压train2017.zip..."
    unzip -q train2017.zip -d images/
    echo "   ✓ train2017图像解压完成"
fi

# 解压验证图像
if [ -f "val2017.zip" ] && [ ! -d "images/val2017" ]; then
    echo "📦 解压val2017.zip..."
    unzip -q val2017.zip -d images/
    echo "   ✓ val2017图像解压完成"
fi

# 解压标准标注
if [ -f "annotations_trainval2017.zip" ] && [ ! -d "annotations/annotations" ]; then
    echo "📦 解压annotations_trainval2017.zip..."
    unzip -q annotations_trainval2017.zip -d annotations/
    echo "   ✓ 标准标注解压完成"
fi

# 解压Stuff标注
if [ -f "stuffthingmaps_trainval2017.zip" ]; then
    echo "📦 解压stuffthingmaps_trainval2017.zip..."
    unzip -q stuffthingmaps_trainval2017.zip -d annotations/
    
    # 移动Stuff标注到正确位置
    if [ -d "annotations/stuffthingmaps_trainval2017" ]; then
        mv annotations/stuffthingmaps_trainval2017/* annotations/
        rmdir annotations/stuffthingmaps_trainval2017 2>/dev/null || true
    fi
    
    # 重命名Stuff标注目录以匹配我们的配置
    if [ -d "annotations/stuffthingmaps_train2017" ] && [ ! -d "annotations/train2017" ]; then
        mv annotations/stuffthingmaps_train2017 annotations/train2017
    fi
    if [ -d "annotations/stuffthingmaps_val2017" ] && [ ! -d "annotations/val2017" ]; then
        mv annotations/stuffthingmaps_val2017 annotations/val2017
    fi
    
    echo "   ✓ Stuff标注解压完成"
fi

echo ""
echo "=========================================="
echo "✅ COCO2017数据集下载和解压完成！"
echo "=========================================="
echo ""
echo "目录结构："
echo "  data/cocostuff/"
echo "    ├── images/"
echo "    │   ├── train2017/"
echo "    │   └── val2017/"
echo "    └── annotations/"
echo "        ├── train2017/"
echo "        └── val2017/"
echo ""

