"""
认证工具
"""
import bcrypt
from functools import wraps
from flask import request
from flask_jwt_extended import get_jwt_identity, verify_jwt_in_request
from models import User, UserRole
from utils.response import error_response


def hash_password(password):
    """
    哈希密码
    
    Args:
        password: 明文密码
    
    Returns:
        哈希后的密码
    """
    return bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')


def verify_password(password, hashed):
    """
    验证密码
    
    Args:
        password: 明文密码
        hashed: 哈希密码
    
    Returns:
        布尔值
    """
    return bcrypt.checkpw(password.encode('utf-8'), hashed.encode('utf-8'))


def get_current_user():
    """
    获取当前登录用户
    
    Returns:
        User对象或None
    """
    try:
        user_id_str = get_jwt_identity()
        user_id = int(user_id_str)  # 转换回整数
        return User.query.get(user_id)
    except:
        return None


def role_required(*roles):
    """
    角色权限装饰器
    
    Args:
        *roles: 允许的角色列表
    
    Usage:
        @role_required(UserRole.ADMIN, UserRole.STAFF)
        def some_function():
            pass
    """
    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            verify_jwt_in_request()
            user = get_current_user()
            
            if not user:
                return error_response(
                    message='用户不存在',
                    code=401,
                    error_code='AUTH_001'
                )
            
            if user.role not in roles:
                return error_response(
                    message='权限不足',
                    code=403,
                    error_code='AUTH_003'
                )
            
            return fn(*args, **kwargs)
        
        return wrapper
    return decorator


def get_client_ip():
    """
    获取客户端IP地址
    
    Returns:
        IP地址字符串
    """
    if request.headers.get('X-Forwarded-For'):
        return request.headers.get('X-Forwarded-For').split(',')[0]
    elif request.headers.get('X-Real-IP'):
        return request.headers.get('X-Real-IP')
    else:
        return request.remote_addr

