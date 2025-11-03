"""
通知工具函数
"""
from models import db, Notification
from datetime import datetime


def create_notification(user_id, title, message, notification_type='system', reservation_id=None):
    """
    创建通知
    
    Args:
        user_id: 用户ID
        title: 通知标题
        message: 通知内容
        notification_type: 通知类型 (reservation_status, system, reminder)
        reservation_id: 关联的预约ID（可选）
    
    Returns:
        Notification对象
    """
    try:
        notification = Notification(
            user_id=user_id,
            title=title,
            message=message,
            notification_type=notification_type,
            reservation_id=reservation_id,
            is_read=False,
            created_at=datetime.now()  # 使用本地时间而不是UTC
        )
        
        db.session.add(notification)
        db.session.commit()
        
        return notification
    except Exception as e:
        db.session.rollback()
        print(f"创建通知失败: {str(e)}")
        return None


def create_approval_notification(reservation):
    """
    创建预约批准通知
    
    Args:
        reservation: Reservation对象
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
    创建预约拒绝通知
    
    Args:
        reservation: Reservation对象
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
    创建预约提醒通知
    
    Args:
        user_id: 用户ID
        reservation: Reservation对象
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
    创建系统通知
    
    Args:
        user_id: 用户ID
        title: 标题
        message: 消息内容
    """
    return create_notification(
        user_id=user_id,
        title=title,
        message=message,
        notification_type='system'
    )


def notify_staff_new_reservation(reservation):
    """
    通知所有管理员和员工有新的预约申请
    
    Args:
        reservation: Reservation对象
    """
    try:
        from models import User, UserRole
        
        # 获取所有管理员和员工
        staff_users = User.query.filter(
            User.role.in_([UserRole.ADMIN, UserRole.STAFF])
        ).all()
        
        title = "新预约申请 📋"
        visitor_name = reservation.visitor.username if reservation.visitor else '未知访客'
        location_name = reservation.location.location_name if reservation.location else '未知地点'
        message = f"访客 {visitor_name} 提交了新的预约申请\n访问日期：{reservation.visit_date}\n访问时间：{reservation.visit_time_start} - {reservation.visit_time_end}\n地点：{location_name}\n访客人数：{reservation.visitor_count}\n请及时审批。"
        
        # 为每个管理员/员工创建通知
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
        
        print(f"✅ 已通知 {created_count} 位管理员/员工有新预约申请")
        return created_count
        
    except Exception as e:
        print(f"❌ 通知管理员/员工失败: {str(e)}")
        return 0

