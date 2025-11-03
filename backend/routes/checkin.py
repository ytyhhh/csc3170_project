"""
签到管理路由
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from models import db, CheckIn, Reservation
from utils.response import success_response, error_response
from datetime import datetime, date

checkin_bp = Blueprint('checkin', __name__)


@checkin_bp.route('', methods=['POST'])
def checkin():
    """
    访客签到
    
    POST /api/v1/checkin
    {
        "qr_code": "QR00000001"
    }
    """
    try:
        data = request.get_json()
        qr_code = data.get('qr_code')
        
        if not qr_code:
            return error_response(message='缺少二维码参数', code=400)
        
        # 查找签到记录
        checkin_record = CheckIn.query.filter_by(qr_code=qr_code).first()
        
        if not checkin_record:
            return error_response(
                message='无效的二维码',
                code=404,
                error_code='CHK_001'
            )
        
        # 获取预约信息
        reservation = checkin_record.reservation
        
        if not reservation:
            return error_response(message='预约不存在', code=404)
        
        # 验证1：预约是否已批准
        if reservation.status != 'approved':
            return error_response(
                message='预约未批准，无法签到',
                code=400,
                error_code='CHK_001'
            )
        
        # 验证2：是否在预约当天
        if reservation.visit_date != date.today():
            return error_response(
                message='只能在预约当天签到',
                code=400,
                error_code='CHK_002'
            )
        
        # 验证3：是否已经签到
        if checkin_record.status in ['checked_in', 'checked_out']:
            return error_response(
                message='已经签到过了',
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
                'visitor_name': reservation.visitor.username,
                'location_name': reservation.location.location_name,
                'checkin_time': checkin_record.checkin_time.isoformat()
            }
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'签到失败: {str(e)}',
            code=500
        )


@checkin_bp.route('/checkout', methods=['POST'])
def checkout():
    """
    访客签出
    
    POST /api/v1/checkin/checkout
    {
        "qr_code": "QR00000001"
    }
    """
    try:
        data = request.get_json()
        qr_code = data.get('qr_code')
        
        if not qr_code:
            return error_response(message='缺少二维码参数', code=400)
        
        # 查找签到记录
        checkin_record = CheckIn.query.filter_by(qr_code=qr_code).first()
        
        if not checkin_record:
            return error_response(message='无效的二维码', code=404)
        
        # 验证：必须先签到
        if checkin_record.status != 'checked_in':
            return error_response(
                message='请先签到',
                code=400,
                error_code='CHK_004'
            )
        
        # 执行签出
        checkin_record.status = 'checked_out'
        checkin_record.checkout_time = datetime.now()  # 使用本地时间
        
        # 更新预约状态为completed
        reservation = checkin_record.reservation
        reservation.status = 'completed'
        
        db.session.commit()
        
        # 计算访问时长
        duration_minutes = int(
            (checkin_record.checkout_time - checkin_record.checkin_time).total_seconds() / 60
        )
        
        return success_response(
            message='✅ 签出成功，感谢您的到访！',
            data={
                'reservation_id': reservation.reservation_id,
                'checkin_time': checkin_record.checkin_time.isoformat(),
                'checkout_time': checkin_record.checkout_time.isoformat(),
                'duration_minutes': duration_minutes
            }
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'签出失败: {str(e)}',
            code=500
        )

