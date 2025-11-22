"""
Notification Management Routes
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
    Get notification list
    
    GET /api/v1/notifications?is_read=false&page=1&limit=20
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        # Get query parameters
        is_read = request.args.get('is_read')
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # Build query
        query = Notification.query.filter_by(user_id=user.user_id)
        
        if is_read is not None:
            read_status = is_read.lower() == 'true'
            query = query.filter_by(is_read=read_status)
        
        # Sort: unread first, then by time descending
        query = query.order_by(Notification.is_read.asc(), Notification.created_at.desc())
        
        # Pagination
        total = query.count()
        notifications = query.offset((page - 1) * limit).limit(limit).all()
        
        # Count unread notifications
        unread_count = Notification.query.filter_by(
            user_id=user.user_id,
            is_read=False
        ).count()
        
        # Convert to dictionary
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
            message=f'Failed to get notification list: {str(e)}',
            code=500
        )


@notifications_bp.route('/<int:notification_id>/read', methods=['PUT'])
@jwt_required()
def mark_as_read(notification_id):
    """
    Mark notification as read
    
    PUT /api/v1/notifications/{notification_id}/read
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        notification = Notification.query.get(notification_id)
        
        if not notification:
            return error_response(message='Notification not found', code=404)
        
        # Permission check
        if notification.user_id != user.user_id:
            return error_response(message='No permission to operate this notification', code=403)
        
        notification.is_read = True
        db.session.commit()
        
        return success_response(message='Marked as read')
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'Failed to mark notification: {str(e)}',
            code=500
        )


@notifications_bp.route('/read-all', methods=['PUT'])
@jwt_required()
def mark_all_as_read():
    """
    Batch mark all notifications as read
    
    PUT /api/v1/notifications/read-all
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        updated = Notification.query.filter_by(
            user_id=user.user_id,
            is_read=False
        ).update({'is_read': True})
        
        db.session.commit()
        
        return success_response(
            message='All marked as read',
            data={'updated_count': updated}
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'Failed to batch mark: {str(e)}',
            code=500
        )

