"""
Database Models
"""
from flask_sqlalchemy import SQLAlchemy
from datetime import datetime
from enum import Enum

db = SQLAlchemy()


class UserRole(str, Enum):
    """User role enumeration"""
    VISITOR = 'visitor'
    STAFF = 'staff'
    ADMIN = 'admin'


class UserStatus(str, Enum):
    """User status enumeration"""
    ACTIVE = 'active'
    INACTIVE = 'inactive'
    BANNED = 'banned'


class NotificationType(str, Enum):
    """Notification type enumeration"""
    APPROVAL = 'approval'
    DENIAL = 'denial'
    REMINDER = 'reminder'
    SYSTEM = 'system'


class User(db.Model):
    """User model"""
    __tablename__ = 'Users'
    
    user_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    username = db.Column(db.String(50), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)
    email = db.Column(db.String(100), unique=True, nullable=False)
    phone = db.Column(db.String(20), nullable=False)
    role = db.Column(db.String(20), default='visitor', nullable=False)  # Using string to avoid enum matching issues
    affiliation = db.Column(db.String(100))
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    status = db.Column(db.String(20), default='active')  # Using string to avoid enum matching issues
    
    # Relationships
    reservations = db.relationship('Reservation', foreign_keys='Reservation.visitor_id', backref='visitor', lazy='dynamic')
    notifications = db.relationship('Notification', backref='user', lazy='dynamic')
    
    def to_dict(self, include_sensitive=False):
        """Convert to dictionary"""
        data = {
            'user_id': self.user_id,
            'username': self.username,
            'email': self.email,
            'phone': self.phone,
            'role': self.role,
            'affiliation': self.affiliation,
            'status': self.status,
            'created_at': self.created_at.isoformat() if self.created_at else None,
            'updated_at': self.updated_at.isoformat() if self.updated_at else None
        }
        if include_sensitive:
            data['password_hash'] = self.password_hash
        return data


class Location(db.Model):
    """Location model"""
    __tablename__ = 'Locations'
    
    location_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    location_name = db.Column(db.String(100), nullable=False)
    location_name_en = db.Column(db.String(100))  # English name
    building = db.Column(db.String(50), nullable=False)
    building_en = db.Column(db.String(50))  # Building English name
    floor = db.Column(db.String(10))
    capacity = db.Column(db.Integer, default=50, nullable=False)
    description = db.Column(db.Text)
    description_en = db.Column(db.Text)  # English description
    is_available = db.Column(db.Boolean, default=True)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    
    # Relationships
    reservations = db.relationship('Reservation', backref='location', lazy='dynamic')
    
    def to_dict(self):
        """Convert to dictionary"""
        return {
            'location_id': self.location_id,
            'location_name': self.location_name,
            'location_name_en': self.location_name_en,
            'building': self.building,
            'building_en': self.building_en,
            'floor': self.floor,
            'capacity': self.capacity,
            'description': self.description,
            'description_en': self.description_en,
            'is_available': self.is_available,
            'created_at': self.created_at.isoformat() if self.created_at else None
        }


class Reservation(db.Model):
    """预约模型"""
    __tablename__ = 'Reservations'
    
    reservation_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    visitor_id = db.Column(db.Integer, db.ForeignKey('Users.user_id'), nullable=False)
    visit_date = db.Column(db.Date, nullable=False)
    visit_time_start = db.Column(db.Time, nullable=False)
    visit_time_end = db.Column(db.Time, nullable=False)
    location_id = db.Column(db.Integer, db.ForeignKey('Locations.location_id'), nullable=False)
    purpose = db.Column(db.String(255), nullable=True)  # 访问目的（可选）
    visitor_count = db.Column(db.Integer, default=1)  # 访客人数
    status = db.Column(db.String(20), default='pending')  # 使用字符串避免枚举匹配问题
    reviewer_id = db.Column(db.Integer, db.ForeignKey('Users.user_id'))
    review_time = db.Column(db.DateTime)
    review_comment = db.Column(db.Text)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    # 关系
    reviewer = db.relationship('User', foreign_keys=[reviewer_id])
    checkin = db.relationship('CheckIn', backref='reservation', uselist=False)
    notifications = db.relationship('Notification', backref='reservation', lazy='dynamic')
    
    def to_dict(self, include_relations=False):
        """转换为字典"""
        data = {
            'reservation_id': self.reservation_id,
            'visitor_id': self.visitor_id,
            'visit_date': self.visit_date.isoformat() if self.visit_date else None,
            'visit_time_start': self.visit_time_start.isoformat() if self.visit_time_start else None,
            'visit_time_end': self.visit_time_end.isoformat() if self.visit_time_end else None,
            # 添加前端兼容的字段名
            'start_time': self.visit_time_start.isoformat() if self.visit_time_start else None,
            'end_time': self.visit_time_end.isoformat() if self.visit_time_end else None,
            'location_id': self.location_id,
            'purpose': self.purpose,
            'visit_purpose': self.purpose,  # 前端兼容字段
            'visitor_count': self.visitor_count,
            'status': self.status,
            'reviewer_id': self.reviewer_id,
            'review_time': self.review_time.isoformat() if self.review_time else None,
            'review_comment': self.review_comment,
            'admin_comment': self.review_comment,  # 前端兼容字段
            'created_at': self.created_at.isoformat() if self.created_at else None,
            'updated_at': self.updated_at.isoformat() if self.updated_at else None
        }
        
        if include_relations:
            # 展平visitor信息到顶层
            if self.visitor:
                visitor_data = self.visitor.to_dict()
                data['username'] = visitor_data.get('username')
                data['email'] = visitor_data.get('email')
                data['phone'] = visitor_data.get('phone')
                data['affiliation'] = visitor_data.get('affiliation')
                data['visitor'] = visitor_data  # 保留完整对象
            
            # 展平location信息到顶层
            if self.location:
                location_data = self.location.to_dict()
                data['location_name'] = location_data.get('location_name')
                data['location_name_en'] = location_data.get('location_name_en')
                data['building_en'] = location_data.get('building_en')
                data['location'] = location_data  # 保留完整对象
            
            # 保留其他关系
            data['reviewer'] = self.reviewer.to_dict() if self.reviewer else None
            data['checkin'] = self.checkin.to_dict() if self.checkin else None
        
        return data


class Notification(db.Model):
    """通知模型"""
    __tablename__ = 'Notifications'
    
    notification_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.Integer, db.ForeignKey('Users.user_id'), nullable=False)
    reservation_id = db.Column(db.Integer, db.ForeignKey('Reservations.reservation_id'))
    title = db.Column(db.String(255), nullable=False, default='系统通知')
    message = db.Column(db.Text, nullable=False)
    notification_type = db.Column(db.String(50), nullable=False, default='system')  # reservation_status, system, reminder
    is_read = db.Column(db.Boolean, default=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    
    def to_dict(self):
        """Convert to dictionary"""
        return {
            'notification_id': self.notification_id,
            'user_id': self.user_id,
            'reservation_id': self.reservation_id,
            'title': self.title,
            'message': self.message,
            'notification_type': self.notification_type,
            'is_read': self.is_read,
            'created_at': self.created_at.isoformat() if self.created_at else None
        }


class CheckIn(db.Model):
    """签到模型"""
    __tablename__ = 'CheckIns'
    
    checkin_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    reservation_id = db.Column(db.Integer, db.ForeignKey('Reservations.reservation_id'), unique=True, nullable=False)
    checkin_time = db.Column(db.DateTime)
    checkout_time = db.Column(db.DateTime)
    qr_code = db.Column(db.String(100), unique=True)
    status = db.Column(db.String(20), default='not_arrived')
    notes = db.Column(db.Text)
    
    def to_dict(self):
        """Convert to dictionary"""
        return {
            'checkin_id': self.checkin_id,
            'reservation_id': self.reservation_id,
            'checkin_time': self.checkin_time.isoformat() if self.checkin_time else None,
            'checkout_time': self.checkout_time.isoformat() if self.checkout_time else None,
            'qr_code': self.qr_code,
            'status': self.status,
            'notes': self.notes
        }


class AuditLog(db.Model):
    """审计日志模型"""
    __tablename__ = 'AuditLogs'
    
    log_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    reservation_id = db.Column(db.Integer, db.ForeignKey('Reservations.reservation_id'))
    operator_id = db.Column(db.Integer, db.ForeignKey('Users.user_id'), nullable=False)
    action = db.Column(db.String(20), nullable=False)
    old_status = db.Column(db.String(20))
    new_status = db.Column(db.String(20))
    details = db.Column(db.Text)
    ip_address = db.Column(db.String(45))
    timestamp = db.Column(db.DateTime, default=datetime.utcnow)
    
    def to_dict(self):
        """Convert to dictionary"""
        return {
            'log_id': self.log_id,
            'reservation_id': self.reservation_id,
            'operator_id': self.operator_id,
            'action': self.action,
            'old_status': self.old_status,
            'new_status': self.new_status,
            'details': self.details,
            'ip_address': self.ip_address,
            'timestamp': self.timestamp.isoformat() if self.timestamp else None
        }


class Blacklist(db.Model):
    """黑名单模型"""
    __tablename__ = 'Blacklist'
    
    blacklist_id = db.Column(db.Integer, primary_key=True, autoincrement=True)
    user_id = db.Column(db.Integer, db.ForeignKey('Users.user_id'), unique=True, nullable=False)
    reason = db.Column(db.Text, nullable=False)
    banned_by = db.Column(db.Integer, db.ForeignKey('Users.user_id'), nullable=False)
    banned_at = db.Column(db.DateTime, default=datetime.utcnow)
    ban_until = db.Column(db.DateTime)
    is_active = db.Column(db.Boolean, default=True)
    
    def to_dict(self):
        """Convert to dictionary"""
        return {
            'blacklist_id': self.blacklist_id,
            'user_id': self.user_id,
            'reason': self.reason,
            'banned_by': self.banned_by,
            'banned_at': self.banned_at.isoformat() if self.banned_at else None,
            'ban_until': self.ban_until.isoformat() if self.ban_until else None,
            'is_active': self.is_active
        }

