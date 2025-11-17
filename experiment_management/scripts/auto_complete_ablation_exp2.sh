#!/bin/bash
# 自动监控训练并在完成后保存结果和评估

PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
WORK_DIR="$PROJECT_ROOT/work_dirs/coco2017_ablation_exp2_lr0.00006_embed256_drop0.0_segformer_b1"
TARGET_ITER=160000
CHECK_INTERVAL=60  # 每60秒检查一次

cd "$PROJECT_ROOT"

echo "=========================================="
echo "自动监控 ablation_exp2 训练"
echo "目标: iter_${TARGET_ITER}"
echo "=========================================="
echo ""

# 激活conda环境
source ~/miniconda3/etc/profile.d/conda.sh
conda activate segformer

while true; do
    # 检查训练进程
    if ! ps aux | grep -E "train.py.*ablation_exp2" | grep -v grep > /dev/null; then
        echo "⚠️  训练进程已停止"
        break
    fi
    
    # 检查是否达到目标迭代
    if [ -f "$WORK_DIR/iter_${TARGET_ITER}.pth" ]; then
        echo ""
        echo "✅ 训练已完成！达到 iter_${TARGET_ITER}"
        break
    fi
    
    # 显示当前进度
    LATEST_CHECKPOINT=$(ls -t "$WORK_DIR"/iter_*.pth 2>/dev/null | head -1)
    if [ -n "$LATEST_CHECKPOINT" ]; then
        ITER_NUM=$(basename "$LATEST_CHECKPOINT" | sed 's/iter_\([0-9]*\)\.pth/\1/')
        PROGRESS=$(echo "scale=1; $ITER_NUM * 100 / $TARGET_ITER" | bc)
        echo "  当前进度: iter_${ITER_NUM} / ${TARGET_ITER} (${PROGRESS}%)"
    fi
    
    sleep $CHECK_INTERVAL
done

echo ""
echo "=========================================="
echo "训练完成，开始保存结果和评估..."
echo "=========================================="

# 保存结果并评估
python "$PROJECT_ROOT/experiment_management/scripts/complete_experiment.py" \
    ablation_exp2 \
    "$PROJECT_ROOT/experiment_management/configs/coco2017_experiments_config.json"

echo ""
echo "=========================================="
echo "✅ 所有任务完成！"
echo "=========================================="

