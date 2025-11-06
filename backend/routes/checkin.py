"""
签到管理路由
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from models import db, CheckIn, Reservation, User
from utils.response import success_response, error_response
from datetime import datetime, date

checkin_bp = Blueprint('checkin', __name__)


@checkin_bp.route('/available', methods=['GET'])
@jwt_required()
def get_available_checkins():
    """
    获取可签到的预约列表
    
    GET /api/v1/checkin/available
    """
    try:
        # 获取当前用户
        current_user_id = get_jwt_identity()
        user = User.query.get(current_user_id)
        
        if not user:
            return error_response(message='用户不存在', code=404)
        
        # 查找当前用户今天已批准的预约
        today = date.today()
        reservations = Reservation.query.filter_by(
            visitor_id=user.user_id,
            visit_date=today,
            status='approved'
        ).all()
        
        # 获取每个预约的签到状态
        result = []
        for reservation in reservations:
            checkin_record = CheckIn.query.filter_by(
                reservation_id=reservation.reservation_id
            ).first()
            
            # 只显示未签到的预约
            if checkin_record and checkin_record.status == 'not_arrived':
                result.append({
                    'reservation_id': reservation.reservation_id,
                    'location_name': reservation.location.location_name,
                    'visit_time_start': reservation.visit_time_start.isoformat(),
                    'visit_time_end': reservation.visit_time_end.isoformat(),
                    'visit_date': reservation.visit_date.isoformat(),
                    'visitor_count': reservation.visitor_count,
                    'purpose': reservation.purpose,
                    'checkin_status': checkin_record.status
                })
        
        return success_response(
            message='获取可签到预约成功',
            data=result
        )
        
    except Exception as e:
        return error_response(
            message=f'获取可签到预约失败: {str(e)}',
            code=500
        )


@checkin_bp.route('', methods=['POST'])
@jwt_required()
def checkin():
    """
    访客签到（指定预约ID）
    
    POST /api/v1/checkin
    {
        "reservation_id": 123
    }
    """
    try:
        data = request.get_json()
        reservation_id = data.get('reservation_id')
        
        if not reservation_id:
            return error_response(message='缺少预约ID', code=400)
        
        # 获取当前用户
        current_user_id = get_jwt_identity()
        user = User.query.get(current_user_id)
        
        if not user:
            return error_response(message='用户不存在', code=404)
        
        # 查找预约
        reservation = Reservation.query.get(reservation_id)
        
        if not reservation:
            return error_response(message='预约不存在', code=404)
        
        # 验证预约归属
        if reservation.visitor_id != user.user_id:
            return error_response(message='无权签到此预约', code=403)
        
        # 验证预约状态
        if reservation.status != 'approved':
            return error_response(
                message='预约未批准，无法签到',
                code=400,
                error_code='CHK_001'
            )
        
        # 验证日期
        if reservation.visit_date != date.today():
            return error_response(
                message='只能在预约当天签到',
                code=400,
                error_code='CHK_002'
            )
        
        # 查找对应的签到记录
        checkin_record = CheckIn.query.filter_by(
            reservation_id=reservation.reservation_id
        ).first()
        
        if not checkin_record:
            return error_response(message='签到记录不存在', code=404)
        
        # 验证：是否已经签到
        if checkin_record.status in ['checked_in', 'checked_out']:
            return error_response(
                message='该预约已经签到过了',
                code=400,
                error_code='CHK_003'
            )
        
        # 执行签到
        checkin_record.status = 'checked_in'
        checkin_record.checkin_time = datetime.now()  # 使用本地时间
        
        db.session.commit()
        
        return success_response(
            message='✅ 签到成功！',
            data={
                'reservation_id': reservation.reservation_id,
                'visitor_name': user.username,
                'location_name': reservation.location.location_name,
                'visit_time_start': reservation.visit_time_start.isoformat(),
                'visit_time_end': reservation.visit_time_end.isoformat(),
                'checkin_time': checkin_record.checkin_time.isoformat()
            }
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'签到失败: {str(e)}',
            code=500
        )

