#!/bin/bash
# 查看消融实验的实时训练日志
# 用法: ./查看消融实验日志.sh [exp1|exp2|status]

PROJECT_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$PROJECT_ROOT" || exit 1

EXP1_DIR="$PROJECT_ROOT/work_dirs/ade20k_ablation_exp1_lr0.0001_embed256_drop0.0_segformer_b1"
EXP2_DIR="$PROJECT_ROOT/work_dirs/ade20k_ablation_exp2_lr0.0001_embed256_drop0.1_segformer_b1"

# 查找最新的日志文件
find_latest_log() {
    local dir=$1
    if [ ! -d "$dir" ]; then
        echo ""
        return
    fi
    
    # 优先查找training.log
    if [ -f "$dir/training.log" ]; then
        echo "$dir/training.log"
        return
    fi
    
    # 否则查找最新的日期日志文件
    local latest=$(ls -t "$dir"/*.log 2>/dev/null | head -1)
    if [ -n "$latest" ]; then
        echo "$latest"
    fi
}

EXP1_LOG=$(find_latest_log "$EXP1_DIR")
EXP2_LOG=$(find_latest_log "$EXP2_DIR")

show_status() {
    echo "=========================================="
    echo "消融实验运行状态"
    echo "=========================================="
    echo ""
    
    # 检查进程
    echo "进程状态:"
    EXP1_RUNNING=$(ps aux | grep "train.py.*ablation_exp1" | grep -v grep | wc -l)
    EXP2_RUNNING=$(ps aux | grep "train.py.*ablation_exp2" | grep -v grep | wc -l)
    
    if [ "$EXP1_RUNNING" -gt 0 ]; then
        echo "  ✅ ablation_exp1: 正在运行 ($EXP1_RUNNING 个进程)"
    else
        echo "  ❌ ablation_exp1: 未运行"
    fi
    
    if [ "$EXP2_RUNNING" -gt 0 ]; then
        echo "  ✅ ablation_exp2: 正在运行 ($EXP2_RUNNING 个进程)"
    else
        echo "  ❌ ablation_exp2: 未运行"
    fi
    echo ""
    
    # 检查GPU使用
    echo "GPU使用情况:"
    nvidia-smi --query-gpu=index,name,utilization.gpu,memory.used,memory.total --format=csv
    echo ""
    
    # 检查日志文件
    echo "日志文件:"
    if [ -n "$EXP1_LOG" ] && [ -f "$EXP1_LOG" ]; then
        EXP1_SIZE=$(ls -lh "$EXP1_LOG" | awk '{print $5}')
        EXP1_LINES=$(wc -l < "$EXP1_LOG" 2>/dev/null || echo "0")
        echo "  ✅ ablation_exp1: $EXP1_LOG ($EXP1_SIZE, $EXP1_LINES 行)"
    else
        echo "  ❌ ablation_exp1: 日志文件不存在"
    fi
    
    if [ -n "$EXP2_LOG" ] && [ -f "$EXP2_LOG" ]; then
        EXP2_SIZE=$(ls -lh "$EXP2_LOG" | awk '{print $5}')
        EXP2_LINES=$(wc -l < "$EXP2_LOG" 2>/dev/null || echo "0")
        echo "  ✅ ablation_exp2: $EXP2_LOG ($EXP2_SIZE, $EXP2_LINES 行)"
    else
        echo "  ❌ ablation_exp2: 日志文件不存在"
    fi
    echo ""
    
    # 显示最新日志
    if [ -n "$EXP1_LOG" ] && [ -f "$EXP1_LOG" ] && [ "$EXP1_RUNNING" -gt 0 ]; then
        echo "ablation_exp1 最新日志 (最后5行):"
        tail -5 "$EXP1_LOG" 2>/dev/null
        echo ""
    fi
    
    if [ -n "$EXP2_LOG" ] && [ -f "$EXP2_LOG" ] && [ "$EXP2_RUNNING" -gt 0 ]; then
        echo "ablation_exp2 最新日志 (最后5行):"
        tail -5 "$EXP2_LOG" 2>/dev/null
        echo ""
    fi
}

show_usage() {
    echo "用法: $0 [exp1|exp2|status]"
    echo ""
    echo "选项:"
    echo "  exp1     - 查看 ablation_exp1 的实时训练日志"
    echo "  exp2     - 查看 ablation_exp2 的实时训练日志"
    echo "  status   - 查看实验运行状态（默认）"
    echo ""
}

case "${1:-status}" in
    exp1)
        if [ -z "$EXP1_LOG" ] || [ ! -f "$EXP1_LOG" ]; then
            echo "❌ 日志文件不存在: $EXP1_DIR"
            echo "请检查实验是否已启动"
            exit 1
        fi
        echo "查看 ablation_exp1 实时训练日志..."
        echo "日志文件: $EXP1_LOG"
        echo "按 Ctrl+C 退出"
        echo ""
        tail -f "$EXP1_LOG"
        ;;
    exp2)
        if [ -z "$EXP2_LOG" ] || [ ! -f "$EXP2_LOG" ]; then
            echo "❌ 日志文件不存在: $EXP2_DIR"
            echo "请检查实验是否已启动"
            exit 1
        fi
        echo "查看 ablation_exp2 实时训练日志..."
        echo "日志文件: $EXP2_LOG"
        echo "按 Ctrl+C 退出"
        echo ""
        tail -f "$EXP2_LOG"
        ;;
    status)
        show_status
        ;;
    *)
        show_usage
        show_status
        ;;
esac
