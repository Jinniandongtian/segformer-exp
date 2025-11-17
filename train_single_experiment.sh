#!/bin/bash
# SegFormer ADE20K单实验训练脚本
# 使用方法: ./train_single_experiment.sh <experiment_name>
# 例如: ./train_single_experiment.sh baseline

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

# 检查配置文件
if [ ! -f "${CONFIG_FILE}" ]; then
    echo -e "${RED}错误: 配置文件不存在: ${CONFIG_FILE}${NC}"
    exit 1
fi

# 显示实验信息
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}开始训练实验: ${EXP_NAME}${NC}"
echo -e "${GREEN}========================================${NC}"
echo "配置文件: ${CONFIG_FILE}"
echo "工作目录: ${WORK_DIR}"
echo ""

# 检查GPU
echo -e "${YELLOW}检查GPU环境...${NC}"
python -c "import torch; print(f'CUDA available: {torch.cuda.is_available()}'); print(f'GPU count: {torch.cuda.device_count()}')"
echo ""

# 创建work_dir
mkdir -p ${WORK_DIR}

# 开始训练
echo -e "${GREEN}开始训练...${NC}"
python tools/train.py ${CONFIG_FILE} \
    --work-dir ${WORK_DIR} \
    2>&1 | tee ${WORK_DIR}/training.log

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}训练完成！${NC}"
echo -e "${GREEN}检查点保存在: ${WORK_DIR}/latest.pth${NC}"
echo -e "${GREEN}========================================${NC}"

