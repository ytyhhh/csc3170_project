"""
Authentication Utilities
"""
import bcrypt
from functools import wraps
from flask import request
from flask_jwt_extended import get_jwt_identity, verify_jwt_in_request
from models import User, UserRole
from utils.response import error_response


def hash_password(password):
    """
    Hash password
    
    Args:
        password: Plain text password
    
    Returns:
        Hashed password
    """
    return bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')


def verify_password(password, hashed):
    """
    Verify password
    
    Args:
        password: Plain text password
        hashed: Hashed password
    
    Returns:
        Boolean value
    """
    return bcrypt.checkpw(password.encode('utf-8'), hashed.encode('utf-8'))


def get_current_user():
    """
    Get current logged-in user
    
    Returns:
        User object or None
    """
    try:
        user_id_str = get_jwt_identity()
        user_id = int(user_id_str)  # Convert back to integer
        return User.query.get(user_id)
    except:
        return None


def role_required(*roles):
    """
    Role permission decorator
    
    Args:
        *roles: List of allowed roles
    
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
                    message='User not found',
                    code=401,
                    error_code='AUTH_001'
                )
            
            if user.role not in roles:
                return error_response(
                    message='Insufficient permissions',
                    code=403,
                    error_code='AUTH_003'
                )
            
            return fn(*args, **kwargs)
        
        return wrapper
    return decorator


def get_client_ip():
    """
    Get client IP address
    
    Returns:
        IP address string
    """
    if request.headers.get('X-Forwarded-For'):
        return request.headers.get('X-Forwarded-For').split(',')[0]
    elif request.headers.get('X-Real-IP'):
        return request.headers.get('X-Real-IP')
    else:
        return request.remote_addr

