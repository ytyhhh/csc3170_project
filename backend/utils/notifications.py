"""
Notification Utility Functions
"""
from models import db, Notification
from datetime import datetime


def create_notification(user_id, title, message, notification_type='system', reservation_id=None):
    """
    Create notification
    
    Args:
        user_id: User ID
        title: Notification title
        message: Notification content
        notification_type: Notification type (reservation_status, system, reminder)
        reservation_id: Associated reservation ID (optional)
    
    Returns:
        Notification object
    """
    try:
        notification = Notification(
            user_id=user_id,
            title=title,
            message=message,
            notification_type=notification_type,
            reservation_id=reservation_id,
            is_read=False,
            created_at=datetime.now()  # Use local time instead of UTC
        )
        
        db.session.add(notification)
        db.session.commit()
        
        return notification
    except Exception as e:
        db.session.rollback()
        print(f"Failed to create notification: {str(e)}")
        return None


def create_approval_notification(reservation):
    """
    Create reservation approval notification
    
    Args:
        reservation: Reservation object
    """
    title = "预约已批准 ✅"
    message = f"您的预约已通过审批！\n访问日期：{reservation.visit_date}\n地点：{reservation.location.location_name if reservation.location else '未知'}\n审批意见：{reservation.review_comment or '无'}"
    
    return create_notification(
        user_id=reservation.visitor_id,
        title=title,
        message=message,
        notification_type='reservation_status',
        reservation_id=reservation.reservation_id
    )


def create_denial_notification(reservation):
    """
    Create reservation denial notification
    
    Args:
        reservation: Reservation object
    """
    title = "预约已拒绝 ❌"
    message = f"很抱歉，您的预约未通过审批。\n访问日期：{reservation.visit_date}\n地点：{reservation.location.location_name if reservation.location else '未知'}\n拒绝原因：{reservation.review_comment or '无'}"
    
    return create_notification(
        user_id=reservation.visitor_id,
        title=title,
        message=message,
        notification_type='reservation_status',
        reservation_id=reservation.reservation_id
    )


def create_reminder_notification(user_id, reservation):
    """
    Create reservation reminder notification
    
    Args:
        user_id: User ID
        reservation: Reservation object
    """
    title = "预约提醒 🔔"
    message = f"您有预约即将到来！\n访问日期：{reservation.visit_date}\n访问时间：{reservation.visit_time_start} - {reservation.visit_time_end}\n地点：{reservation.location.location_name if reservation.location else '未知'}\n请准时到达。"
    
    return create_notification(
        user_id=user_id,
        title=title,
        message=message,
        notification_type='reminder',
        reservation_id=reservation.reservation_id
    )


def create_system_notification(user_id, title, message):
    """
    Create system notification
    
    Args:
        user_id: User ID
        title: Title
        message: Message content
    """
    return create_notification(
        user_id=user_id,
        title=title,
        message=message,
        notification_type='system'
    )


def notify_staff_new_reservation(reservation):
    """
    Notify all admins and staff about new reservation application
    
    Args:
        reservation: Reservation object
    """
    try:
        from models import User, UserRole
        
        # Get all admins and staff
        staff_users = User.query.filter(
            User.role.in_([UserRole.ADMIN, UserRole.STAFF])
        ).all()
        
        title = "新预约申请 📋"
        visitor_name = reservation.visitor.username if reservation.visitor else '未知访客'
        location_name = reservation.location.location_name if reservation.location else '未知地点'
        message = f"访客 {visitor_name} 提交了新的预约申请\n访问日期：{reservation.visit_date}\n访问时间：{reservation.visit_time_start} - {reservation.visit_time_end}\n地点：{location_name}\n访客人数：{reservation.visitor_count}\n请及时审批。"
        
        # Create notification for each admin/staff
        created_count = 0
        for staff_user in staff_users:
            notification = create_notification(
                user_id=staff_user.user_id,
                title=title,
                message=message,
                notification_type='reservation_status',
                reservation_id=reservation.reservation_id
            )
            if notification:
                created_count += 1
        
        print(f"✅ Notified {created_count} admins/staff about new reservation")
        return created_count
        
    except Exception as e:
        print(f"❌ Failed to notify admins/staff: {str(e)}")
        return 0

