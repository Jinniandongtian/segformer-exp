#!/bin/bash
# 检查COCO2017数据集完整性

DATA_DIR="/root/autodl-tmp/SegFormer-master/data/cocostuff"
cd "$DATA_DIR" || exit 1

echo "=========================================="
echo "COCO2017数据集完整性检查"
echo "=========================================="
echo ""

# 检查图像文件
echo "📸 图像文件："
if [ -d "images/train2017" ]; then
    TRAIN_IMGS=$(ls images/train2017/*.jpg 2>/dev/null | wc -l)
    echo "  ✅ train2017: $TRAIN_IMGS 张图像"
else
    echo "  ❌ train2017目录不存在"
fi

if [ -d "images/val2017" ]; then
    VAL_IMGS=$(ls images/val2017/*.jpg 2>/dev/null | wc -l)
    echo "  ✅ val2017: $VAL_IMGS 张图像"
else
    echo "  ❌ val2017目录不存在"
fi

echo ""
echo "📝 标注文件："
if [ -d "annotations/train2017" ]; then
    TRAIN_ANNS=$(ls annotations/train2017/*.png 2>/dev/null | wc -l)
    echo "  ✅ train2017: $TRAIN_ANNS 个标注文件"
    if [ "$TRAIN_ANNS" -eq 0 ]; then
        echo "    ⚠️  目录存在但无PNG文件"
    fi
else
    echo "  ❌ train2017目录不存在"
fi

if [ -d "annotations/val2017" ]; then
    VAL_ANNS=$(ls annotations/val2017/*.png 2>/dev/null | wc -l)
    echo "  ✅ val2017: $VAL_ANNS 个标注文件"
    if [ "$VAL_ANNS" -eq 0 ]; then
        echo "    ⚠️  目录存在但无PNG文件"
    fi
else
    echo "  ❌ val2017目录不存在"
fi

echo ""
echo "=========================================="
if [ -d "annotations/train2017" ] && [ -d "annotations/val2017" ] && \
   [ "$(ls annotations/train2017/*.png 2>/dev/null | wc -l)" -gt 0 ] && \
   [ "$(ls annotations/val2017/*.png 2>/dev/null | wc -l)" -gt 0 ]; then
    echo "✅ COCO2017数据集准备完成！"
    exit 0
else
    echo "❌ COCO2017数据集未准备完成"
    echo ""
    echo "请参考: experiment_management/docs/COCO2017数据集下载说明.md"
    exit 1
fi
