"""
Blacklist Management Routes
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from models import db, Blacklist, User, UserRole
from utils.response import success_response, error_response, paginated_response
from utils.auth import get_current_user, role_required
from datetime import datetime
from pydantic import BaseModel, Field
from typing import Optional

blacklist_bp = Blueprint('blacklist', __name__)


class AddBlacklistRequest(BaseModel):
    """添加黑名单请求模型"""
    user_id: int
    reason: str
    ban_until: Optional[str] = None  # ISO格式日期，None表示永久封禁


class UpdateBlacklistRequest(BaseModel):
    """更新黑名单请求模型"""
    reason: Optional[str] = None
    ban_until: Optional[str] = None
    is_active: Optional[bool] = None


@blacklist_bp.route('', methods=['GET'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def get_blacklist():
    """
    Get blacklist
    
    GET /api/v1/blacklist?is_active=true&page=1&limit=20
    """
    try:
        # Get查询参数
        is_active = request.args.get('is_active')
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # Build查询
        query = Blacklist.query
        
        if is_active is not None:
            active_status = is_active.lower() == 'true'
            query = query.filter_by(is_active=active_status)
        
        # 排序：生效中的在前，按封禁时间倒序
        query = query.order_by(
            Blacklist.is_active.desc(),
            Blacklist.banned_at.desc()
        )
        
        # 分页
        total = query.count()
        blacklist_items = query.offset((page - 1) * limit).limit(limit).all()
        
        # Get用户信息并转换为字典
        items = []
        for item in blacklist_items:
            item_dict = item.to_dict()
            
            # Get被封禁用户信息
            user = User.query.get(item.user_id)
            if user:
                item_dict['user'] = {
                    'username': user.username,
                    'email': user.email,
                    'phone': user.phone,
                    'affiliation': user.affiliation
                }
            
            # Get操作人信息
            banned_by_user = User.query.get(item.banned_by)
            if banned_by_user:
                item_dict['banned_by_user'] = {
                    'username': banned_by_user.username
                }
            
            items.append(item_dict)
        
        return paginated_response(
            items=items,
            total=total,
            page=page,
            limit=limit
        )
        
    except Exception as e:
        return error_response(
            message=f'获取黑名单列表失败: {str(e)}',
            code=500
        )


@blacklist_bp.route('', methods=['POST'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def add_to_blacklist():
    """
    添加用户到黑名单
    
    POST /api/v1/blacklist
    {
        "user_id": 1,
        "reason": "多次预约未到场",
        "ban_until": "2025-12-31T23:59:59"  // 可选，不填则永久封禁
    }
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        data = request.get_json()
        req = AddBlacklistRequest(**data)
        
        # Check用户是否存在
        target_user = User.query.get(req.user_id)
        if not target_user:
            return error_response(message='目标用户不存在', code=404)
        
        # 不能封禁管理员
        if target_user.role == UserRole.ADMIN:
            return error_response(message='不能封禁管理员', code=403)
        
        # Check是否已在黑名单中
        existing = Blacklist.query.filter_by(user_id=req.user_id).first()
        if existing and existing.is_active:
            return error_response(message='该用户已在黑名单中', code=400)
        
        # 如果存在但未激活，则重新激活
        if existing:
            existing.reason = req.reason
            existing.banned_by = user.user_id
            existing.banned_at = datetime.now()  # 使用本地时间
            existing.ban_until = datetime.fromisoformat(req.ban_until) if req.ban_until else None
            existing.is_active = True
            blacklist_item = existing
        else:
            # Create新的黑名单记录
            blacklist_item = Blacklist(
                user_id=req.user_id,
                reason=req.reason,
                banned_by=user.user_id,
                ban_until=datetime.fromisoformat(req.ban_until) if req.ban_until else None
            )
            db.session.add(blacklist_item)
        
        db.session.commit()
        
        return success_response(
            message='已添加到黑名单',
            data=blacklist_item.to_dict()
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'添加黑名单失败: {str(e)}',
            code=500
        )


@blacklist_bp.route('/<int:blacklist_id>', methods=['PUT'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def update_blacklist(blacklist_id):
    """
    更新黑名单记录
    
    PUT /api/v1/blacklist/{blacklist_id}
    {
        "reason": "更新的原因",
        "ban_until": "2025-12-31T23:59:59",
        "is_active": false
    }
    """
    try:
        blacklist_item = Blacklist.query.get(blacklist_id)
        
        if not blacklist_item:
            return error_response(message='Blacklist record not found', code=404)
        
        data = request.get_json()
        req = UpdateBlacklistRequest(**data)
        
        # Update字段
        if req.reason is not None:
            blacklist_item.reason = req.reason
        
        if req.ban_until is not None:
            blacklist_item.ban_until = datetime.fromisoformat(req.ban_until) if req.ban_until else None
        
        if req.is_active is not None:
            blacklist_item.is_active = req.is_active
        
        db.session.commit()
        
        return success_response(
            message='黑名单记录已更新',
            data=blacklist_item.to_dict()
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'更新黑名单失败: {str(e)}',
            code=500
        )


@blacklist_bp.route('/<int:blacklist_id>', methods=['DELETE'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def remove_from_blacklist(blacklist_id):
    """
    从黑名单中移除用户（设置为非激活状态）
    
    DELETE /api/v1/blacklist/{blacklist_id}
    """
    try:
        blacklist_item = Blacklist.query.get(blacklist_id)
        
        if not blacklist_item:
            return error_response(message='Blacklist record not found', code=404)
        
        # 设置为非激活状态（软删除）
        blacklist_item.is_active = False
        
        db.session.commit()
        
        return success_response(
            message='已从黑名单中移除',
            data=blacklist_item.to_dict()
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'移除黑名单失败: {str(e)}',
            code=500
        )


@blacklist_bp.route('/check/<int:user_id>', methods=['GET'])
@jwt_required()
def check_blacklist_status(user_id):
    """
    检查用户是否在黑名单中
    
    GET /api/v1/blacklist/check/{user_id}
    """
    try:
        blacklist_item = Blacklist.query.filter_by(
            user_id=user_id,
            is_active=True
        ).first()
        
        if not blacklist_item:
            return success_response(
                message='用户不在黑名单中',
                data={'is_blacklisted': False}
            )
        
        # Check是否已过期
        if blacklist_item.ban_until and blacklist_item.ban_until < datetime.now():  # 使用本地时间比较
            # 自动解除封禁
            blacklist_item.is_active = False
            db.session.commit()
            
            return success_response(
                message='封禁已过期，自动解除',
                data={'is_blacklisted': False}
            )
        
        return success_response(
            message='用户在黑名单中',
            data={
                'is_blacklisted': True,
                'reason': blacklist_item.reason,
                'banned_at': blacklist_item.banned_at.isoformat(),
                'ban_until': blacklist_item.ban_until.isoformat() if blacklist_item.ban_until else None
            }
        )
        
    except Exception as e:
        return error_response(
            message=f'检查黑名单状态失败: {str(e)}',
            code=500
        )

