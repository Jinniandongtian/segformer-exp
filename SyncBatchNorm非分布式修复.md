# SyncBatchNorm非分布式环境修复

## 问题

```
RuntimeError: Default process group has not been initialized, please make sure to call init_process_group.
```

## 原因

`SyncBatchNorm` 在非分布式环境下会尝试调用 `torch.distributed.get_world_size()`，导致错误。

## 解决方案

修改了 `/root/miniconda3/envs/segformer/lib/python3.8/site-packages/mmcv/utils/parrots_wrapper.py` 中的 `SyncBatchNorm` 类，添加了 `forward` 方法，在非分布式环境下自动使用 `BatchNorm` 的行为。

### 修改内容

1. 在 `forward` 方法中检查分布式环境是否已初始化
2. 如果未初始化，使用 `torch.nn.functional.batch_norm` 代替 `SyncBatchNorm`
3. 捕获可能的 `RuntimeError`，确保在单GPU/CPU环境下正常工作

### 工作原理

- 检查 `torch.distributed.is_available()` 和 `torch.distributed.is_initialized()`
- 如果未初始化，使用标准的 `batch_norm` 函数
- 如果已初始化，使用原始的 `SyncBatchNorm` 行为

## 测试

修复后，重新运行训练：

```bash
cd /root/autodl-tmp/SegFormer-master
source $(conda info --base)/etc/profile.d/conda.sh
conda activate segformer
bash train_single_experiment.sh baseline
```

现在 `SyncBatchNorm` 应该可以在单GPU/CPU环境下正常工作了。

