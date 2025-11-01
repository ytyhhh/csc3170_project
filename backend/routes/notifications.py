"""
通知管理路由
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from models import db, Notification
from utils.response import success_response, error_response, paginated_response
from utils.auth import get_current_user

notifications_bp = Blueprint('notifications', __name__)


@notifications_bp.route('', methods=['GET'])
@jwt_required()
def get_notifications():
    """
    获取通知列表
    
    GET /api/v1/notifications?is_read=false&page=1&limit=20
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='用户不存在', code=404)
        
        # 获取查询参数
        is_read = request.args.get('is_read')
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # 构建查询
        query = Notification.query.filter_by(user_id=user.user_id)
        
        if is_read is not None:
            read_status = is_read.lower() == 'true'
            query = query.filter_by(is_read=read_status)
        
        # 排序：未读在前，按时间倒序
        query = query.order_by(Notification.is_read.asc(), Notification.created_at.desc())
        
        # 分页
        total = query.count()
        notifications = query.offset((page - 1) * limit).limit(limit).all()
        
        # 统计未读数量
        unread_count = Notification.query.filter_by(
            user_id=user.user_id,
            is_read=False
        ).count()
        
        # 转换为字典
        items = [n.to_dict() for n in notifications]
        
        return success_response(
            data={
                'total': total,
                'unread_count': unread_count,
                'page': page,
                'limit': limit,
                'items': items
            }
        )
        
    except Exception as e:
        return error_response(
            message=f'获取通知列表失败: {str(e)}',
            code=500
        )


@notifications_bp.route('/<int:notification_id>/read', methods=['PUT'])
@jwt_required()
def mark_as_read(notification_id):
    """
    标记通知为已读
    
    PUT /api/v1/notifications/{notification_id}/read
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='用户不存在', code=404)
        
        notification = Notification.query.get(notification_id)
        
        if not notification:
            return error_response(message='通知不存在', code=404)
        
        # 权限检查
        if notification.user_id != user.user_id:
            return error_response(message='无权操作此通知', code=403)
        
        notification.is_read = True
        db.session.commit()
        
        return success_response(message='已标记为已读')
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'标记通知失败: {str(e)}',
            code=500
        )


@notifications_bp.route('/read-all', methods=['PUT'])
@jwt_required()
def mark_all_as_read():
    """
    批量标记所有通知为已读
    
    PUT /api/v1/notifications/read-all
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='用户不存在', code=404)
        
        updated = Notification.query.filter_by(
            user_id=user.user_id,
            is_read=False
        ).update({'is_read': True})
        
        db.session.commit()
        
        return success_response(
            message='已全部标记为已读',
            data={'updated_count': updated}
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'批量标记失败: {str(e)}',
            code=500
        )

