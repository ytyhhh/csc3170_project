"""
用户管理路由
"""
from flask import Blueprint
from flask_jwt_extended import jwt_required
from utils.response import success_response, error_response
from utils.auth import get_current_user

users_bp = Blueprint('users', __name__)


@users_bp.route('/me', methods=['GET'])
@jwt_required()
def get_my_profile():
    """
    获取当前用户信息
    
    GET /api/v1/users/me
    """
    try:
        user = get_current_user()
        
        if not user:
            return error_response(
                message='用户不存在',
                code=404
            )
        
        return success_response(data=user.to_dict())
        
    except Exception as e:
        return error_response(
            message=f'获取用户信息失败: {str(e)}',
            code=500
        )

