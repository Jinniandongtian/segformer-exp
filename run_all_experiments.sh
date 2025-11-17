#!/bin/bash
# SegFormer ADE20K实验执行脚本
# 功能：自动执行所有训练和评估实验

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 项目根目录
PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd ${PROJECT_ROOT}

# 检查GPU可用性
echo -e "${GREEN}检查GPU环境...${NC}"
python -c "import torch; print(f'CUDA available: {torch.cuda.is_available()}'); print(f'GPU count: {torch.cuda.device_count()}')"

# 创建结果目录
RESULTS_DIR="./experiment_results"
mkdir -p ${RESULTS_DIR}

# 实验配置列表
declare -A EXPERIMENTS=(
    ["baseline"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py|work_dirs/baseline_b1_ade20k"
    ["lr_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.lr_experiment1.py|work_dirs/lr_exp1_b1_ade20k"
    ["wd_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.wd_experiment1.py|work_dirs/wd_exp1_b1_ade20k"
    ["decoder_embed_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.decoder_embed_exp1.py|work_dirs/decoder_embed_exp1_b1_ade20k"
    ["dropout_exp1"]="local_configs/segformer/B1/segformer.b1.512x512.ade.160k.dropout_exp1.py|work_dirs/dropout_exp1_b1_ade20k"
)

# 函数：训练单个实验
train_experiment() {
    local exp_name=$1
    local config_file=$2
    local work_dir=$3
    
    echo -e "${YELLOW}========================================${NC}"
    echo -e "${GREEN}开始训练实验: ${exp_name}${NC}"
    echo -e "${YELLOW}配置文件: ${config_file}${NC}"
    echo -e "${YELLOW}工作目录: ${work_dir}${NC}"
    echo -e "${YELLOW}========================================${NC}"
    
    # 检查配置文件是否存在
    if [ ! -f "${config_file}" ]; then
        echo -e "${RED}错误: 配置文件不存在: ${config_file}${NC}"
        return 1
    fi
    
    # 创建work_dir
    mkdir -p ${work_dir}
    
    # 开始训练
    python tools/train.py ${config_file} \
        --work-dir ${work_dir} \
        2>&1 | tee ${work_dir}/training.log
    
    echo -e "${GREEN}实验 ${exp_name} 训练完成！${NC}"
    echo ""
}

# 函数：评估单个实验
evaluate_experiment() {
    local exp_name=$1
    local config_file=$2
    local work_dir=$3
    
    echo -e "${YELLOW}========================================${NC}"
    echo -e "${GREEN}开始评估实验: ${exp_name}${NC}"
    echo -e "${YELLOW}配置文件: ${config_file}${NC}"
    echo -e "${YELLOW}检查点: ${work_dir}/latest.pth${NC}"
    echo -e "${YELLOW}========================================${NC}"
    
    # 检查检查点是否存在
    if [ ! -f "${work_dir}/latest.pth" ]; then
        echo -e "${RED}错误: 检查点不存在: ${work_dir}/latest.pth${NC}"
        return 1
    fi
    
    # 创建评估结果目录
    eval_dir="${work_dir}/evaluation"
    mkdir -p ${eval_dir}
    
    # 开始评估
    python tools/test.py \
        ${config_file} \
        ${work_dir}/latest.pth \
        --eval mIoU \
        --eval-options "classwise=True" \
        2>&1 | tee ${eval_dir}/metrics.txt
    
    echo -e "${GREEN}实验 ${exp_name} 评估完成！${NC}"
    echo ""
}

# 主程序
main() {
    local mode=$1
    
    if [ -z "$mode" ]; then
        echo -e "${YELLOW}使用方法: $0 [train|eval|all]${NC}"
        echo "  train: 只训练所有实验"
        echo "  eval:  只评估所有实验"
        echo "  all:   训练并评估所有实验"
        exit 1
    fi
    
    # 训练模式
    if [ "$mode" == "train" ] || [ "$mode" == "all" ]; then
        echo -e "${GREEN}开始训练所有实验...${NC}"
        for exp_name in "${!EXPERIMENTS[@]}"; do
            IFS='|' read -r config_file work_dir <<< "${EXPERIMENTS[$exp_name]}"
            train_experiment ${exp_name} ${config_file} ${work_dir}
        done
    fi
    
    # 评估模式
    if [ "$mode" == "eval" ] || [ "$mode" == "all" ]; then
        echo -e "${GREEN}开始评估所有实验...${NC}"
        for exp_name in "${!EXPERIMENTS[@]}"; do
            IFS='|' read -r config_file work_dir <<< "${EXPERIMENTS[$exp_name]}"
            evaluate_experiment ${exp_name} ${config_file} ${work_dir}
        done
        
        # 生成结果汇总
        echo -e "${GREEN}生成结果汇总...${NC}"
        if [ -f "scripts/collect_results.py" ]; then
            python scripts/collect_results.py
        else
            echo -e "${YELLOW}警告: 结果汇总脚本不存在，跳过${NC}"
        fi
    fi
    
    echo -e "${GREEN}所有实验完成！${NC}"
}

# 执行主程序
main "$@"

