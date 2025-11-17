#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
修复torch._six兼容性问题
解决timm无法导入的问题
"""

import os
import sys

def fix_torch_six():
    """修复torch._six缺少container_abcs的问题"""
    try:
        import torch
        torch_path = os.path.dirname(torch.__file__)
        six_file = os.path.join(torch_path, '_six.py')
        
        if not os.path.exists(six_file):
            print(f"未找到torch._six.py文件: {six_file}")
            return False
        
        with open(six_file, 'r') as f:
            content = f.read()
        
        if 'container_abcs' in content:
            print("✓ torch._six已包含container_abcs")
            return True
        
        # 添加container_abcs
        fix_code = '''

# Fix for timm compatibility (PyTorch 1.10+ removed container_abcs)
try:
    from collections.abc import Iterable, Mapping, Sequence
except ImportError:
    from collections import Iterable, Mapping, Sequence

container_abcs = (Iterable, Mapping, Sequence)
'''
        
        with open(six_file, 'a') as f:
            f.write(fix_code)
        
        print("✓ 已修复torch._six兼容性")
        return True
        
    except Exception as e:
        print(f"✗ 修复失败: {e}")
        return False

if __name__ == '__main__':
    print("修复torch._six兼容性问题...")
    if fix_torch_six():
        print("修复完成！")
        sys.exit(0)
    else:
        print("修复失败！")
        sys.exit(1)

