"""
Admin Routes
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from models import db, Reservation, UserRole, Location
from utils.response import success_response, error_response, paginated_response
from utils.auth import get_current_user, role_required
from utils.notifications import create_approval_notification, create_denial_notification
from datetime import datetime

admin_bp = Blueprint('admin', __name__)


def auto_reject_expired_reservations():
    """
    自动拒绝所有过期的待审批预约
    返回被拒绝的预约数量
    """
    try:
        # Get当前日期和时间
        now = datetime.now()
        current_date = now.date()
        current_time = now.time()
        
        # Query所有待审批的预约
        pending_reservations = Reservation.query.filter_by(status='pending').all()
        
        rejected_count = 0
        for reservation in pending_reservations:
            # Check预约日期是否已过
            if reservation.visit_date < current_date:
                # 日期已过，直接拒绝
                reservation.status = 'denied'
                reservation.review_time = datetime.now()
                reservation.review_comment = '系统自动拒绝：预约时间已过期'
                rejected_count += 1
            elif reservation.visit_date == current_date and reservation.visit_time_end:
                # 如果是今天，检查结束时间是否已过
                if reservation.visit_time_end < current_time:
                    reservation.status = 'denied'
                    reservation.review_time = datetime.now()
                    reservation.review_comment = '系统自动拒绝：预约时间已过期'
                    rejected_count += 1
        
        if rejected_count > 0:
            db.session.commit()
            print(f"自动拒绝了 {rejected_count} 个过期预约")
        
        return rejected_count
        
    except Exception as e:
        db.session.rollback()
        print(f"自动拒绝过期预约失败: {str(e)}")
        return 0


def auto_process_expired_approved_reservations():
    """
    自动处理过期的已批准预约
    - 如果已签到但未签退：保持approved状态
    - 如果未签到：标记为completed，备注"访客未到"
    返回处理的预约数量
    """
    try:
        from models import CheckIn
        
        # Get当前日期
        current_date = datetime.now().date()
        
        # Query所有已批准的预约
        approved_reservations = Reservation.query.filter_by(status='approved').all()
        
        processed_count = 0
        for reservation in approved_reservations:
            # 只处理访问日期已过的预约
            if reservation.visit_date < current_date:
                # Find对应的签到记录
                checkin = CheckIn.query.filter_by(reservation_id=reservation.reservation_id).first()
                
                if checkin:
                    if checkin.status == 'not_arrived':
                        # 访客未到，标记为已完成（未到）
                        reservation.status = 'completed'
                        reservation.updated_at = datetime.now()
                        checkin.notes = f'访客未到，预约日期：{reservation.visit_date}'
                        processed_count += 1
                    elif checkin.status == 'checked_in':
                        # 已签到但未签退，强制签退
                        checkin.status = 'checked_out'
                        checkin.checkout_time = datetime.now()
                        checkin.notes = f'系统自动签退：超过访问日期'
                        reservation.status = 'completed'
                        reservation.updated_at = datetime.now()
                        processed_count += 1
                    # 如果已经是checked_out状态，预约状态应该已经是completed，不需要处理
                else:
                    # 没有签到记录（异常情况），直接标记为completed
                    reservation.status = 'completed'
                    reservation.updated_at = datetime.now()
                    processed_count += 1
        
        if processed_count > 0:
            db.session.commit()
            print(f"自动处理了 {processed_count} 个过期的已批准预约")
        
        return processed_count
        
    except Exception as e:
        db.session.rollback()
        print(f"自动处理过期已批准预约失败: {str(e)}")
        return 0


@admin_bp.route('/reservations/pending', methods=['GET'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def get_pending_reservations():
    """
    获取待审批预约列表
    
    GET /api/v1/admin/reservations/pending?page=1&limit=20
    """
    try:
        # 先自动拒绝所有过期的待审批预约
        auto_reject_expired_reservations()
        # 自动处理过期的已批准预约
        auto_process_expired_approved_reservations()
        
        # Get查询参数
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # Query待审批预约
        query = Reservation.query.filter_by(status='pending')
        
        # 按访问日期排序（紧急的在前）
        query = query.order_by(
            Reservation.visit_date.asc(),
            Reservation.created_at.asc()
        )
        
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
            message=f'获取待审批列表失败: {str(e)}',
            code=500
        )


@admin_bp.route('/reservations/<int:reservation_id>/approve', methods=['POST'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def approve_reservation(reservation_id):
    """
    审批通过预约
    
    POST /api/v1/admin/reservations/{reservation_id}/approve
    {
        "comment": "欢迎访问"
    }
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
        
        if reservation.status != 'pending':
            return error_response(
                message='只能审批待审批状态的预约',
                code=400,
                error_code='RES_007'
            )
        
        # Check预约时间是否已过期
        now = datetime.now()
        current_date = now.date()
        current_time = now.time()
        
        is_expired = False
        if reservation.visit_date < current_date:
            is_expired = True
        elif reservation.visit_date == current_date and reservation.visit_time_end:
            if reservation.visit_time_end < current_time:
                is_expired = True
        
        if is_expired:
            # 自动拒绝过期预约
            reservation.status = 'denied'
            reservation.reviewer_id = user.user_id
            reservation.review_time = datetime.now()  # 使用本地时间
            reservation.review_comment = '系统自动拒绝：预约时间已过期'
            db.session.commit()
            
            return error_response(
                message='无法批准已过期的预约，系统已自动拒绝',
                code=400,
                error_code='RES_008'
            )
        
        data = request.get_json() or {}
        comment = data.get('comment', '审批通过')
        
        # Update预约状态
        reservation.status = 'approved'
        reservation.reviewer_id = user.user_id
        reservation.review_time = datetime.now()  # 使用本地时间
        reservation.review_comment = comment
        
        db.session.commit()
        
        # 发送通知给访客
        try:
            create_approval_notification(reservation)
        except Exception as e:
            print(f"发送审批通知失败: {str(e)}")
        
        return success_response(
            message='预约已批准',
            data=reservation.to_dict(include_relations=True)
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'审批失败: {str(e)}',
            code=500
        )


@admin_bp.route('/reservations/<int:reservation_id>/deny', methods=['POST'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def deny_reservation(reservation_id):
    """
    审批拒绝预约
    
    POST /api/v1/admin/reservations/{reservation_id}/deny
    {
        "reason": "该时段已满"
    }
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
        
        if reservation.status != 'pending':
            return error_response(
                message='只能审批待审批状态的预约',
                code=400,
                error_code='RES_007'
            )
        
        data = request.get_json() or {}
        reason = data.get('reason', '审批未通过')
        
        # Update预约状态
        reservation.status = 'denied'
        reservation.reviewer_id = user.user_id
        reservation.review_time = datetime.now()  # 使用本地时间
        reservation.review_comment = reason
        
        db.session.commit()
        
        # 发送通知给访客
        try:
            create_denial_notification(reservation)
        except Exception as e:
            print(f"发送拒绝通知失败: {str(e)}")
        
        return success_response(
            message='预约已拒绝',
            data=reservation.to_dict(include_relations=True)
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'拒绝失败: {str(e)}',
            code=500
        )


@admin_bp.route('/reservations', methods=['GET'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def get_all_reservations():
    """
    查看所有预约（带筛选）
    
    GET /api/v1/admin/reservations?status=all&date_from=2025-11-01&date_to=2025-11-30&page=1&limit=20
    """
    try:
        # 先自动拒绝所有过期的待审批预约
        auto_reject_expired_reservations()
        # 自动处理过期的已批准预约
        auto_process_expired_approved_reservations()
        
        # Get查询参数
        status = request.args.get('status', 'all')
        date_from = request.args.get('date_from')
        date_to = request.args.get('date_to')
        location_id = request.args.get('location_id')
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # Build查询
        query = Reservation.query
        
        if status != 'all':
            # 直接使用字符串过滤
            query = query.filter_by(status=status)
        
        if date_from:
            query = query.filter(Reservation.visit_date >= date_from)
        
        if date_to:
            query = query.filter(Reservation.visit_date <= date_to)
        
        if location_id:
            query = query.filter_by(location_id=int(location_id))
        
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


@admin_bp.route('/reports/visitor-stats', methods=['GET'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def get_visitor_stats():
    """
    获取访客统计数据
    
    GET /api/v1/admin/reports/visitor-stats?start_date=2025-11-01&end_date=2025-11-30
    """
    try:
        start_date = request.args.get('start_date')
        end_date = request.args.get('end_date')
        
        # Build查询 - 返回真实数据（包含 approved 和 completed 状态）
        from sqlalchemy import Integer, cast, or_
        query = db.session.query(
            Reservation.visit_date,
            db.func.count(Reservation.reservation_id).label('reservation_count'),
            db.func.sum(
                db.case(
                    (or_(Reservation.status == 'approved', Reservation.status == 'completed'), 1),
                    else_=0
                )
            ).label('approved_count'),
            db.func.sum(
                db.case(
                    (or_(Reservation.status == 'approved', Reservation.status == 'completed'), Reservation.visitor_count),
                    else_=0
                )
            ).label('visitor_count'),
            db.func.sum(Reservation.visitor_count).label('total_visitor_count')  # 所有预约的总访客数
        )
        
        if start_date:
            query = query.filter(Reservation.visit_date >= start_date)
        if end_date:
            query = query.filter(Reservation.visit_date <= end_date)
        
        query = query.group_by(Reservation.visit_date).order_by(Reservation.visit_date)
        
        results = query.all()
        
        data = [
            {
                'visit_date': str(row.visit_date),
                'reservation_count': int(row.reservation_count or 0),
                'approved_count': int(row.approved_count or 0),
                'visitor_count': int(row.visitor_count or 0),
                'total_visitor_count': int(row.total_visitor_count or 0),  # 所有预约的总访客数
            }
            for row in results
        ]
        
        return success_response(data=data)
        
    except Exception as e:
        return error_response(
            message=f'获取访客统计失败: {str(e)}',
            code=500
        )


@admin_bp.route('/reports/location-usage', methods=['GET'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def get_location_usage():
    """
    获取地点使用统计
    
    GET /api/v1/admin/reports/location-usage?start_date=2025-11-01&end_date=2025-11-30
    """
    try:
        start_date = request.args.get('start_date')
        end_date = request.args.get('end_date')
        
        # Build查询 - 连接Location表获取真实地点使用数据（包含 approved 和 completed 状态）
        from sqlalchemy import Integer, cast, or_
        query = db.session.query(
            Location.location_name,
            Location.location_name_en,
            Location.building.label('category'),
            Location.building_en,
            db.func.count(Reservation.reservation_id).label('reservation_count'),
            db.func.sum(
                db.case(
                    (or_(Reservation.status == 'approved', Reservation.status == 'completed'), 1),
                    else_=0
                )
            ).label('approved_count'),
            db.func.sum(
                db.case(
                    (or_(Reservation.status == 'approved', Reservation.status == 'completed'), Reservation.visitor_count),
                    else_=0
                )
            ).label('total_visitors'),
            db.func.avg(
                db.case(
                    (or_(Reservation.status == 'approved', Reservation.status == 'completed'), Reservation.visitor_count),
                    else_=None
                )
            ).label('avg_visitors')
        ).join(
            Reservation, Location.location_id == Reservation.location_id
        )
        
        if start_date:
            query = query.filter(Reservation.visit_date >= start_date)
        if end_date:
            query = query.filter(Reservation.visit_date <= end_date)
        
        query = query.group_by(
            Location.location_name,
            Location.location_name_en,
            Location.building,
            Location.building_en
        ).order_by(
            db.func.count(Reservation.reservation_id).desc()
        )
        
        results = query.all()
        
        data = [
            {
                'location_name': row.location_name,
                'location_name_en': row.location_name_en,
                'category': row.category,
                'building_en': row.building_en,
                'reservation_count': int(row.reservation_count or 0),
                'approved_count': int(row.approved_count or 0),
                'total_visitors': int(row.total_visitors or 0),
                'avg_visitors': float(row.avg_visitors) if row.avg_visitors else 0.0,
            }
            for row in results
        ]
        
        return success_response(data=data)
        
    except Exception as e:
        return error_response(
            message=f'获取地点统计失败: {str(e)}',
            code=500
        )

