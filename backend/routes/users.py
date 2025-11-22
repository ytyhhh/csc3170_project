"""
User Management Routes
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
    Get current user information
    
    GET /api/v1/users/me
    """
    try:
        user = get_current_user()
        
        if not user:
            return error_response(
                message='User not found',
                code=404
            )
        
        return success_response(data=user.to_dict())
        
    except Exception as e:
        return error_response(
            message=f'Failed to get user information: {str(e)}',
            code=500
        )

