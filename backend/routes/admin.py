"""
管理员功能路由
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required
from models import db, Reservation, UserRole, Location
from utils.response import success_response, error_response, paginated_response
from utils.auth import get_current_user, role_required
from datetime import datetime

admin_bp = Blueprint('admin', __name__)


@admin_bp.route('/reservations/pending', methods=['GET'])
@jwt_required()
@role_required(UserRole.STAFF, UserRole.ADMIN)
def get_pending_reservations():
    """
    获取待审批预约列表
    
    GET /api/v1/admin/reservations/pending?page=1&limit=20
    """
    try:
        # 获取查询参数
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # 查询待审批预约
        query = Reservation.query.filter_by(status='pending')
        
        # 按访问日期排序（紧急的在前）
        query = query.order_by(
            Reservation.visit_date.asc(),
            Reservation.created_at.asc()
        )
        
        # 分页
        total = query.count()
        reservations = query.offset((page - 1) * limit).limit(limit).all()
        
        # 转换为字典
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
            return error_response(message='用户不存在', code=404)
        
        reservation = Reservation.query.get(reservation_id)
        
        if not reservation:
            return error_response(
                message='预约不存在',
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
        comment = data.get('comment', '审批通过')
        
        # 更新预约状态
        reservation.status = 'approved'
        reservation.reviewer_id = user.user_id
        reservation.review_time = datetime.utcnow()
        reservation.review_comment = comment
        
        db.session.commit()
        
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
            return error_response(message='用户不存在', code=404)
        
        reservation = Reservation.query.get(reservation_id)
        
        if not reservation:
            return error_response(
                message='预约不存在',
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
        
        # 更新预约状态
        reservation.status = 'denied'
        reservation.reviewer_id = user.user_id
        reservation.review_time = datetime.utcnow()
        reservation.review_comment = reason
        
        db.session.commit()
        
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
        # 获取查询参数
        status = request.args.get('status', 'all')
        date_from = request.args.get('date_from')
        date_to = request.args.get('date_to')
        location_id = request.args.get('location_id')
        page = int(request.args.get('page', 1))
        limit = int(request.args.get('limit', 20))
        
        # 构建查询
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
        
        # 转换为字典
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
        
        # 构建查询 - 返回真实数据（包含 approved 和 completed 状态）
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
        
        # 构建查询 - 连接Location表获取真实地点使用数据（包含 approved 和 completed 状态）
        from sqlalchemy import Integer, cast, or_
        query = db.session.query(
            Location.location_name,
            Location.building.label('category'),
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
            Location.building
        ).order_by(
            db.func.count(Reservation.reservation_id).desc()
        )
        
        results = query.all()
        
        data = [
            {
                'location_name': row.location_name,
                'category': row.category,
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

