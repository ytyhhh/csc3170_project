"""
Authentication Routes
"""
from flask import Blueprint, request
from flask_jwt_extended import create_access_token, jwt_required, get_jwt_identity
from models import db, User, UserStatus
from utils.response import success_response, error_response
from utils.auth import hash_password, verify_password
from pydantic import BaseModel, EmailStr, validator
import re

auth_bp = Blueprint('auth', __name__)


# 数据验证模型
class RegisterRequest(BaseModel):
    """注册请求模型"""
    username: str
    password: str
    email: EmailStr
    phone: str
    affiliation: str = None
    
    @validator('username')
    def validate_username(cls, v):
        if not 3 <= len(v) <= 50:
            raise ValueError('用户名长度必须在3-50之间')
        if not re.match(r'^[a-zA-Z0-9_]+$', v):
            raise ValueError('用户名只能包含字母、数字和下划线')
        return v
    
    @validator('password')
    def validate_password(cls, v):
        if len(v) < 6:
            raise ValueError('密码长度至少6位')
        return v
    
    @validator('phone')
    def validate_phone(cls, v):
        if not re.match(r'^1[3-9]\d{9}$', v):
            raise ValueError('手机号格式不正确')
        return v


class LoginRequest(BaseModel):
    """登录请求模型"""
    username: str
    password: str


@auth_bp.route('/register', methods=['POST'])
def register():
    """
    User registration
    
    POST /api/v1/auth/register
    {
        "username": "zhang_parent",
        "password": "password123",
        "email": "zhang@example.com",
        "phone": "13900139001",
        "affiliation": "家长"
    }
    """
    try:
        data = request.get_json()
        
        # 数据验证
        try:
            req = RegisterRequest(**data)
        except Exception as e:
            return error_response(
                message='请求参数验证失败',
                code=400,
                details={'field': str(e)}
            )
        
        # Check用户名是否存在
        if User.query.filter_by(username=req.username).first():
            return error_response(
                message='Username already exists',
                code=409,
                error_code='AUTH_004'
            )
        
        # Check邮箱是否存在
        if User.query.filter_by(email=req.email).first():
            return error_response(
                message='邮箱已被注册',
                code=409,
                error_code='AUTH_005'
            )
        
        # Create用户
        user = User(
            username=req.username,
            password_hash=hash_password(req.password),
            email=req.email,
            phone=req.phone,
            affiliation=req.affiliation
        )
        
        db.session.add(user)
        db.session.commit()
        
        return success_response(
            message='Registration successful',
            code=201,
            data=user.to_dict()
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'注册失败: {str(e)}',
            code=500
        )


@auth_bp.route('/login', methods=['POST'])
def login():
    """
    User login
    
    POST /api/v1/auth/login
    {
        "username": "zhang_parent",
        "password": "password123"
    }
    """
    try:
        data = request.get_json()
        
        # 数据验证
        try:
            req = LoginRequest(**data)
        except Exception as e:
            return error_response(
                message='请求参数验证失败',
                code=400
            )
        
        # Find用户
        user = User.query.filter_by(username=req.username).first()
        
        if not user:
            return error_response(
                message='Invalid username or password',
                code=401,
                error_code='AUTH_001'
            )
        
        # Verify密码
        if not verify_password(req.password, user.password_hash):
            return error_response(
                message='Invalid username or password',
                code=401,
                error_code='AUTH_001'
            )
        
        # Check账户状态
        user_status = user.status if isinstance(user.status, str) else user.status.value
        if user_status == 'banned':
            return error_response(
                message='账户已被封禁',
                code=403,
                error_code='AUTH_003'
            )
        
        if user_status == 'inactive':
            return error_response(
                message='账户未激活',
                code=403,
                error_code='AUTH_006'
            )
        
        # 生成JWT Token（user_id必须转为字符串）
        access_token = create_access_token(identity=str(user.user_id))
        
        return success_response(
            message='Login successful',
            data={
                'token': access_token,
                'user': user.to_dict(),
                'expires_in': 86400  # 24小时
            }
        )
        
    except Exception as e:
        return error_response(
            message=f'登录失败: {str(e)}',
            code=500
        )


@auth_bp.route('/logout', methods=['POST'])
@jwt_required()
def logout():
    """
    用户退出
    
    POST /api/v1/auth/logout
    Headers: Authorization: Bearer {token}
    """
    # 在实际应用中，可以将token加入黑名单
    # 这里简化处理，客户端直接删除token即可
    
    return success_response(message='退出成功')


@auth_bp.route('/me', methods=['GET'])
@jwt_required()
def get_current_user_info():
    """
    获取当前用户信息
    
    GET /api/v1/auth/me
    Headers: Authorization: Bearer {token}
    """
    try:
        user_id_str = get_jwt_identity()
        user_id = int(user_id_str)  # Convert回整数
        user = User.query.get(user_id)
        
        if not user:
            return error_response(
                message='User not found',
                code=404
            )
        
        return success_response(data=user.to_dict())
        
    except Exception as e:
        return error_response(
            message=f'获取用户信息失败: {str(e)}',
            code=500
        )

