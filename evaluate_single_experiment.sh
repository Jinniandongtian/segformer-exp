#!/bin/bash
# SegFormer ADE20K单实验评估脚本
# 使用方法: ./evaluate_single_experiment.sh <experiment_name>
# 例如: ./evaluate_single_experiment.sh baseline

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 项目根目录
PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd ${PROJECT_ROOT}

# 实验配置映射
declare -A EXPERIMENTS=(
    ["baseline"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py|work_dirs/baseline_b1_ade20k"
    ["lr_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py|work_dirs/lr_exp1_b1_ade20k"
    ["wd_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py|work_dirs/wd_exp1_b1_ade20k"
    ["decoder_embed_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py|work_dirs/decoder_embed_exp1_b1_ade20k"
    ["dropout_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py|work_dirs/dropout_exp1_b1_ade20k"
)

# 检查参数
if [ $# -eq 0 ]; then
    echo -e "${RED}错误: 请指定实验名称${NC}"
    echo "可用实验:"
    for exp_name in "${!EXPERIMENTS[@]}"; do
        echo "  - ${exp_name}"
    done
    exit 1
fi

EXP_NAME=$1

# 检查实验是否存在
if [ -z "${EXPERIMENTS[$EXP_NAME]}" ]; then
    echo -e "${RED}错误: 未知的实验名称: ${EXP_NAME}${NC}"
    echo "可用实验:"
    for exp_name in "${!EXPERIMENTS[@]}"; do
        echo "  - ${exp_name}"
    done
    exit 1
fi

# 解析配置
IFS='|' read -r CONFIG_FILE WORK_DIR <<< "${EXPERIMENTS[$EXP_NAME]}"

# 检查检查点
CHECKPOINT="${WORK_DIR}/latest.pth"
if [ ! -f "${CHECKPOINT}" ]; then
    echo -e "${RED}错误: 检查点不存在: ${CHECKPOINT}${NC}"
    echo "请先训练模型或检查路径是否正确"
    exit 1
fi

# 显示实验信息
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}开始评估实验: ${EXP_NAME}${NC}"
echo -e "${GREEN}========================================${NC}"
echo "配置文件: ${CONFIG_FILE}"
echo "检查点: ${CHECKPOINT}"
echo ""

# 创建评估结果目录
EVAL_DIR="${WORK_DIR}/evaluation"
mkdir -p ${EVAL_DIR}

# 开始评估
echo -e "${GREEN}开始评估...${NC}"
python tools/test.py \
    ${CONFIG_FILE} \
    ${CHECKPOINT} \
    --eval mIoU \
    --eval-options "classwise=True" \
    2>&1 | tee ${EVAL_DIR}/metrics.txt

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}评估完成！${NC}"
echo -e "${GREEN}结果保存在: ${EVAL_DIR}/metrics.txt${NC}"
echo -e "${GREEN}========================================${NC}"

