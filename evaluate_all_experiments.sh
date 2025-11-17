#!/bin/bash
# SegFormer ADE20K实验评估脚本
# 功能：评估所有已训练的模型

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 项目根目录
PROJECT_ROOT="/root/autodl-tmp/SegFormer-master"
cd ${PROJECT_ROOT}

# 创建结果汇总目录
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

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}SegFormer ADE20K 实验评估${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# 评估所有实验
for exp_name in "${!EXPERIMENTS[@]}"; do
    IFS='|' read -r config_file work_dir <<< "${EXPERIMENTS[$exp_name]}"
    
    echo -e "${YELLOW}评估实验: ${exp_name}${NC}"
    echo -e "配置文件: ${config_file}"
    echo -e "工作目录: ${work_dir}"
    
    # 检查检查点是否存在
    if [ ! -f "${work_dir}/latest.pth" ]; then
        echo -e "${RED}警告: 检查点不存在，跳过: ${work_dir}/latest.pth${NC}"
        echo ""
        continue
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
done

# 生成结果汇总
echo -e "${GREEN}生成结果汇总...${NC}"
if [ -f "scripts/collect_results.py" ]; then
    python scripts/collect_results.py
else
    echo -e "${YELLOW}警告: 结果汇总脚本不存在，使用简单汇总${NC}"
    cat > ${RESULTS_DIR}/results_summary.txt << EOF
========================================
SegFormer ADE20K 实验结果汇总
========================================
生成时间: $(date)
EOF

    for exp_name in "${!EXPERIMENTS[@]}"; do
        IFS='|' read -r config_file work_dir <<< "${EXPERIMENTS[$exp_name]}"
        eval_dir="${work_dir}/evaluation"
        
        if [ -f "${eval_dir}/metrics.txt" ]; then
            echo "" >> ${RESULTS_DIR}/results_summary.txt
            echo "实验: ${exp_name}" >> ${RESULTS_DIR}/results_summary.txt
            echo "配置文件: ${config_file}" >> ${RESULTS_DIR}/results_summary.txt
            echo "----------------------------------------" >> ${RESULTS_DIR}/results_summary.txt
            # 提取mIoU结果
            grep -E "mIoU|mean IoU" ${eval_dir}/metrics.txt >> ${RESULTS_DIR}/results_summary.txt || echo "未找到mIoU结果" >> ${RESULTS_DIR}/results_summary.txt
        fi
    done
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}所有实验评估完成！${NC}"
echo -e "${GREEN}结果汇总保存在: ${RESULTS_DIR}/results_summary.txt${NC}"
echo -e "${GREEN}========================================${NC}"

