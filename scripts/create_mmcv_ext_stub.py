#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
创建mmcv._ext stub模块
当mmcv-full无法编译时使用此脚本创建stub模块
"""

import os
import sys

def create_mmcv_ext_stub():
    """创建mmcv._ext stub模块"""
    try:
        import mmcv
        mmcv_path = os.path.dirname(mmcv.__file__)
        ext_path = os.path.join(mmcv_path, '_ext')
        
        # 创建_ext目录
        os.makedirs(ext_path, exist_ok=True)
        
        # 创建__init__.py
        init_file = os.path.join(ext_path, '__init__.py')
        
        stub_code = '''# Stub module for mmcv._ext
# This is a workaround when mmcv-full cannot be compiled
# Some features may not work properly

def load_ext(name, funcs):
    """Stub function for ext_loader.load_ext"""
    import warnings
    warnings.warn(f"mmcv._ext is not available, {name} functionality may be limited")
    # 返回一个mock对象
    class MockExt:
        def __getattr__(self, name):
            def mock_func(*args, **kwargs):
                warnings.warn(f"{name} is not available in mmcv._ext stub")
                return None
            return mock_func
    return MockExt()

__all__ = ['load_ext']
'''
        
        with open(init_file, 'w') as f:
            f.write(stub_code)
        
        print(f"✓ 已创建mmcv._ext stub模块")
        print(f"  路径: {ext_path}")
        return True
        
    except Exception as e:
        print(f"✗ 创建失败: {e}")
        return False

if __name__ == '__main__':
    print("创建mmcv._ext stub模块...")
    if create_mmcv_ext_stub():
        print("✓ 创建成功！")
        print("注意: 某些需要_ext的功能可能无法使用")
        sys.exit(0)
    else:
        print("✗ 创建失败！")
        sys.exit(1)

