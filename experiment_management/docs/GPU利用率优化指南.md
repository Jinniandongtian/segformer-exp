# GPU利用率优化完整指南

## 📊 当前状态

- **GPU**: NVIDIA GeForce RTX 4090 (24GB)
- **GPU利用率**: ~30% (很低)
- **GPU内存使用**: ~2.5GB / 24GB (仅10%)
- **当前Batch Size**: 2 (太小)
- **数据加载时间**: 0.004-0.007s (很快，不是瓶颈)
- **计算时间**: ~0.15s/迭代

## 🎯 优化目标

- **目标GPU利用率**: 60-80%
- **预期速度提升**: 3-4倍
- **预期训练时间**: 从7-8小时降至2-3小时

## 🚀 快速应用优化

### 方法1: 使用自动化脚本（最简单）

```bash
cd /root/autodl-tmp/SegFormer-master
bash apply_gpu_optimization.sh
```

这个脚本会：
- ✅ 检查并停止当前训练（如果需要）
- ✅ 备份原配置文件
- ✅ 自动应用优化配置
- ✅ 调整学习率

### 方法2: 手动修改配置文件

**修改**: `local_configs/segformer/B1/segformer.b1.512x512.ade.160k.py`

```python
# 原始配置
data = dict(samples_per_gpu=2)

# 优化后配置
data = dict(
    samples_per_gpu=8,  # 从2增加到8
    workers_per_gpu=8,  # 从4增加到8
    pin_memory=True,    # 加速GPU数据传输
    persistent_workers=True,  # 保持worker进程
)

# 学习率调整（必须！）
optimizer = dict(..., lr=0.00024)  # 从0.00006改为0.00024 (×4)
```

## 📈 预期效果

| 指标 | 优化前 | 优化后 | 提升 |
|------|--------|--------|------|
| Batch Size | 2 | 8 | 4× |
| GPU利用率 | 30% | 60-80% | 2-3× |
| 单次迭代时间 | 0.15s | 0.04-0.05s | 3-4× |
| GPU内存使用 | 2.5GB | 8-10GB | - |
| 总训练时间 | 7-8小时 | 2-3小时 | 3-4× |

## ⚠️ 重要注意事项

1. **学习率必须调整**: `lr_new = lr_old × (batch_size_new / batch_size_old)`
2. **先测试**: 建议先从batch_size=4开始测试
3. **监控内存**: 确保不会OOM（内存不足）

## 🔍 验证优化效果

```bash
# 监控GPU利用率
watch -n 1 nvidia-smi

# 查看训练速度
tail -f work_dirs/baseline_b1_ade20k/training.log | grep "time:"
```

预期看到：
- GPU利用率 >60%
- 单次迭代时间 <0.05s
- GPU内存使用 8-12GB

