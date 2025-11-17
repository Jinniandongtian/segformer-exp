#!/bin/bash
# 实时监控COCO2017下载进度

DATA_DIR="/root/autodl-tmp/SegFormer-master/data/cocostuff"
TARGET_SIZE_TRAIN=18850000000  # 约18GB

while true; do
    clear
    echo "=========================================="
    echo "COCO2017数据集下载实时监控"
    echo "时间: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "=========================================="
    echo ""
    
    if [ -f "$DATA_DIR/train2017.zip" ]; then
        CURRENT_SIZE=$(stat -f%z "$DATA_DIR/train2017.zip" 2>/dev/null || stat -c%s "$DATA_DIR/train2017.zip" 2>/dev/null)
        CURRENT_SIZE_GB=$(echo "scale=2; $CURRENT_SIZE / 1024 / 1024 / 1024" | bc)
        TARGET_SIZE_GB=$(echo "scale=2; $TARGET_SIZE_TRAIN / 1024 / 1024 / 1024" | bc)
        PERCENT=$(echo "scale=1; $CURRENT_SIZE * 100 / $TARGET_SIZE_TRAIN" | bc)
        
        echo "📥 train2017.zip 下载进度:"
        echo "   当前大小: ${CURRENT_SIZE_GB} GB"
        echo "   目标大小: ${TARGET_SIZE_GB} GB"
        echo "   完成度: ${PERCENT}%"
        
        # 进度条
        BAR_LENGTH=50
        FILLED=$(echo "scale=0; $PERCENT * $BAR_LENGTH / 100" | bc)
        BAR=$(printf "%${FILLED}s" | tr ' ' '=')
        printf "   [%-${BAR_LENGTH}s] %s%%\n" "$BAR" "$PERCENT"
    fi
    
    echo ""
    echo "已完成的文件:"
    [ -f "$DATA_DIR/val2017.zip" ] && echo "  ✓ val2017.zip ($(du -h "$DATA_DIR/val2017.zip" | cut -f1))"
    [ -f "$DATA_DIR/annotations_trainval2017.zip" ] && echo "  ✓ annotations_trainval2017.zip ($(du -h "$DATA_DIR/annotations_trainval2017.zip" | cut -f1))"
    
    echo ""
    echo "按 Ctrl+C 退出监控"
    sleep 5
done

