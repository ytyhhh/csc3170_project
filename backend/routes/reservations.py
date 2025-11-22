"""
Reservation Management Routes
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from models import db, Reservation, Location, User, CheckIn, Blacklist
from utils.response import success_response, error_response, paginated_response
from utils.auth import get_current_user
from utils.notifications import notify_staff_new_reservation
from utils.transaction import transaction_required
from pydantic import BaseModel, validator
from datetime import datetime, date, time
from typing import Optional

reservations_bp = Blueprint('reservations', __name__)


class CreateReservationRequest(BaseModel):
    """创建预约请求模型"""
    visit_date: date
    visit_time_start: time
    visit_time_end: time
    location_id: int
    purpose: Optional[str] = None
    visitor_count: int = 1  # 访客人数，默认1
    
    @validator('visit_date')
    def validate_visit_date(cls, v):
        if v < date.today():
            raise ValueError('预约日期不能是过去的日期')
        # 允许所有日期（已移除周末限制以便演示）
        # weekday = v.weekday()
        # if weekday not in [5, 6]:  # Monday=0, Sunday=6
        #     raise ValueError('只能预约公休日（周六、周日）')
        return v
    
    @validator('visit_time_start')
    def validate_start_time(cls, v):
        # 开放时间为 09:00-18:00
        if v.hour < 9 or v.hour >= 18:
            raise ValueError('开始时间必须在 09:00-18:00 之间')
        return v
    
    @validator('visit_time_end')
    def validate_end_time(cls, v, values):
        # 结束时间不能晚于 18:00
        if v.hour < 9 or v.hour > 18:
            raise ValueError('结束时间必须在 09:00-18:00 之间')
        # 结束时间必须晚于开始时间
        if 'visit_time_start' in values and v <= values['visit_time_start']:
            raise ValueError('结束时间必须晚于开始时间')
        return v
    
    @validator('purpose')
    def validate_purpose(cls, v):
        # 允许空值或None
        if v and len(v) > 255:
            raise ValueError('访问目的不能超过255个字符')
        return v


@reservations_bp.route('', methods=['POST'])
@jwt_required()
def create_reservation():
    """
    Create reservation
    
    POST /api/v1/reservations
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        # Check用户是否在黑名单中
        blacklist_entry = Blacklist.query.filter_by(
            user_id=user.user_id,
            is_active=True
        ).first()
        
        if blacklist_entry:
            # Check是否过期
            if blacklist_entry.ban_until and blacklist_entry.ban_until < datetime.now():
                # 已过期，自动解除
                blacklist_entry.is_active = False
                db.session.commit()
            else:
                # 仍在封禁期内
                ban_info = f"永久封禁" if not blacklist_entry.ban_until else f"封禁至 {blacklist_entry.ban_until.strftime('%Y-%m-%d %H:%M')}"
                return error_response(
                    message=f'您已被加入黑名单，无法创建预约。原因：{blacklist_entry.reason}。{ban_info}',
                    code=403,
                    error_code='BLACKLIST_001'
                )
        
        data = request.get_json()
        
        # 数据验证
        try:
            req = CreateReservationRequest(**data)
        except Exception as e:
            return error_response(
                message='请求参数验证失败',
                code=400,
                details={'error': str(e)}
            )
        
        # Check地点是否存在且可用
        location = Location.query.get(req.location_id)
        if not location:
            return error_response(
                message='Location not found',
                code=404,
                error_code='LOC_001'
            )
        
        if not location.is_available:
            return error_response(
                message='该地点暂不可预约',
                code=400,
                error_code='LOC_002'
            )
        
        # Check时间是否合理
        if req.visit_time_end <= req.visit_time_start:
            return error_response(
                message='结束时间必须晚于开始时间',
                code=400,
                error_code='RES_002'
            )
        
        # Check是否有时间冲突（简单版，完整版在数据库触发器中）
        conflicts = Reservation.query.filter(
            Reservation.location_id == req.location_id,
            Reservation.visit_date == req.visit_date,
            Reservation.status.in_(['pending', 'approved']),
            db.or_(
                db.and_(
                    Reservation.visit_time_start < req.visit_time_end,
                    Reservation.visit_time_end > req.visit_time_start
                )
            )
        ).count()
        
        if conflicts >= location.capacity:
            return error_response(
                message='该时段已满，请选择其他时间',
                code=409,
                error_code='RES_004'
            )
        
        # Create预约
        reservation = Reservation(
            visitor_id=user.user_id,
            visit_date=req.visit_date,
            visit_time_start=req.visit_time_start,
            visit_time_end=req.visit_time_end,
            location_id=req.location_id,
            purpose=req.purpose,
            visitor_count=req.visitor_count,
            status='pending'
        )
        
        db.session.add(reservation)
        db.session.commit()
        
        # 生成二维码
        qr_code = f"QR{str(reservation.reservation_id).zfill(8)}"
        checkin = CheckIn(
            reservation_id=reservation.reservation_id,
            qr_code=qr_code,
            status='not_arrived'
        )
        db.session.add(checkin)
        db.session.commit()
        
        # 通知所有管理员和员工有新预约申请
        try:
            notify_staff_new_reservation(reservation)
        except Exception as e:
            print(f"发送新预约通知失败: {str(e)}")
        
        result = reservation.to_dict(include_relations=True)
        result['qr_code'] = qr_code
        
        return success_response(
            message='预约创建成功，请等待审批',
            code=201,
            data=result
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'创建预约失败: {str(e)}',
            code=500
        )


@reservations_bp.route('/my', methods=['GET'])
@jwt_required()
def get_my_reservations():
    """
    Get my reservations列表
    
    GET /api/v1/reservations/my?status=all&page=1&limit=10
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        # Get查询参数
        status = request.args.get('status', 'all')
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # Build查询
        query = Reservation.query.filter_by(visitor_id=user.user_id)
        
        if status != 'all':
            try:
                status_enum = ReservationStatus(status)
                query = query.filter_by(status=status_enum)
            except ValueError:
                return error_response(message='无效的状态参数', code=400)
        
        # 排序
        query = query.order_by(Reservation.created_at.desc())
        
        # 分页
        total = query.count()
        reservations = query.offset((page - 1) * limit).limit(limit).all()
        
        # Convert为字典
        items = [r.to_dict(include_relations=True) for r in reservations]
        
        return paginated_response(
            items=items,
            total=total,
            page=page,
            limit=limit
        )
        
    except Exception as e:
        return error_response(
            message=f'获取预约列表失败: {str(e)}',
            code=500
        )


@reservations_bp.route('/<int:reservation_id>', methods=['GET'])
@jwt_required()
def get_reservation(reservation_id):
    """
    Get reservation details
    
    GET /api/v1/reservations/{reservation_id}
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        reservation = Reservation.query.get(reservation_id)
        
        if not reservation:
            return error_response(
                message='Reservation not found',
                code=404,
                error_code='RES_001'
            )
        
        # 权限检查：只能查看自己的预约（管理员除外）
        if reservation.visitor_id != user.user_id and user.role.value == 'visitor':
            return error_response(
                message='无权查看此预约',
                code=403
            )
        
        return success_response(
            data=reservation.to_dict(include_relations=True)
        )
        
    except Exception as e:
        return error_response(
            message=f'获取预约详情失败: {str(e)}',
            code=500
        )


@reservations_bp.route('/<int:reservation_id>', methods=['PUT'])
@jwt_required()
def update_reservation(reservation_id):
    """
    修改预约
    
    PUT /api/v1/reservations/{reservation_id}
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        reservation = Reservation.query.get(reservation_id)
        
        if not reservation:
            return error_response(
                message='Reservation not found',
                code=404,
                error_code='RES_001'
            )
        
        # 权限检查
        if reservation.visitor_id != user.user_id:
            return error_response(
                message='无权修改此预约',
                code=403
            )
        
        # 状态检查：只能修改pending或approved状态的预约
        if reservation.status not in ['pending', 'approved']:
            return error_response(
                message='该预约状态不允许修改',
                code=400,
                error_code='RES_007'
            )
        
        data = request.get_json()
        
        # 数据验证
        try:
            req = CreateReservationRequest(**data)
        except Exception as e:
            return error_response(
                message='请求参数验证失败',
                code=400,
                details={'error': str(e)}
            )
        
        # Update预约信息
        reservation.visit_date = req.visit_date
        reservation.visit_time_start = req.visit_time_start
        reservation.visit_time_end = req.visit_time_end
        reservation.location_id = req.location_id
        reservation.purpose = req.purpose
        
        # 如果修改了已批准的预约，重置为待审批
        if reservation.status == 'approved':
            reservation.status = 'pending'
            reservation.reviewer_id = None
            reservation.review_time = None
            reservation.review_comment = '[需重新审批] 原因：预约信息已修改'
        
        db.session.commit()
        
        return success_response(
            message='预约已修改' + ('，需重新审批' if reservation.status == 'pending' else ''),
            data=reservation.to_dict(include_relations=True)
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'修改预约失败: {str(e)}',
            code=500
        )


@reservations_bp.route('/<int:reservation_id>', methods=['DELETE'])
@jwt_required()
@transaction_required
def cancel_reservation(reservation_id):
    """
    取消预约（带事务保护）
    
    DELETE /api/v1/reservations/{reservation_id}
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='User not found', code=404)
        
        reservation = Reservation.query.get(reservation_id)
        
        if not reservation:
            return error_response(
                message='Reservation not found',
                code=404,
                error_code='RES_001'
            )
        
        # 权限检查
        if reservation.visitor_id != user.user_id:
            return error_response(
                message='无权取消此预约',
                code=403
            )
        
        # 状态检查
        if reservation.status in ['completed', 'cancelled']:
            return error_response(
                message='该预约已完成或已取消，无法操作',
                code=400,
                error_code='RES_007'
            )
        
        # Update状态为已取消
        reservation.status = 'cancelled'
        db.session.commit()
        
        return success_response(message='预约已取消')
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'取消预约失败: {str(e)}',
            code=500
        )

