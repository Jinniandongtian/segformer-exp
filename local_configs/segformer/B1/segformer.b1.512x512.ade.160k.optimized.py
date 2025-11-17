_base_ = [
    '../../_base_/models/segformer.py',
    '../../_base_/datasets/ade20k_repeat.py',
    '../../_base_/default_runtime.py',
    '../../_base_/schedules/schedule_160k_adamw.py'
]

# model settings
norm_cfg = dict(type='SyncBN', requires_grad=True)
find_unused_parameters = True
model = dict(
    type='EncoderDecoder',
    pretrained='pretrained/mit_b1.pth',
    backbone=dict(
        type='mit_b1',
        style='pytorch'),
    decode_head=dict(
        type='SegFormerHead',
        in_channels=[64, 128, 320, 512],
        in_index=[0, 1, 2, 3],
        feature_strides=[4, 8, 16, 32],
        channels=128,
        dropout_ratio=0.1,
        num_classes=150,
        norm_cfg=norm_cfg,
        align_corners=False,
        decoder_params=dict(embed_dim=256),
        loss_decode=dict(type='CrossEntropyLoss', use_sigmoid=False, loss_weight=1.0)),
    # model training and testing settings
    train_cfg=dict(),
    test_cfg=dict(mode='whole'))

# optimizer
# 注意：batch size增加后，需要相应调整学习率
# 线性缩放规则：lr_new = lr_old * (batch_size_new / batch_size_old)
# 如果batch从2增加到8，学习率应该从0.00006增加到0.00024
optimizer = dict(_delete_=True, type='AdamW', lr=0.00024, betas=(0.9, 0.999), weight_decay=0.01,
                 paramwise_cfg=dict(custom_keys={'pos_block': dict(decay_mult=0.),
                                                 'norm': dict(decay_mult=0.),
                                                 'head': dict(lr_mult=10.)
                                                 }))

lr_config = dict(_delete_=True, policy='poly',
                 warmup='linear',
                 warmup_iters=1500,
                 warmup_ratio=1e-6,
                 power=1.0, min_lr=0.0, by_epoch=False)

# 优化配置：增加batch size和worker数量
# 原始: samples_per_gpu=2, workers_per_gpu=4
# 优化后: samples_per_gpu=8, workers_per_gpu=8
# 预期GPU利用率提升: 30% -> 60-80%
# 预期训练速度提升: 3-4倍
data = dict(
    samples_per_gpu=8,  # 从2增加到8 (可根据GPU内存调整到16)
    workers_per_gpu=8,  # 从4增加到8 (数据加载加速)
    pin_memory=True,    # 启用pin_memory加速GPU数据传输
    persistent_workers=True,  # 保持worker进程，减少创建开销
)
evaluation = dict(interval=16000, metric='mIoU')

# 可选：启用混合精度训练（进一步加速）
# fp16 = dict(loss_scale=512.0)
