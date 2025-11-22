"""
Analytics Routes
Provides visitor traffic prediction, location usage trends, popular recommendations and other analytics features
"""
from flask import Blueprint, jsonify, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from sqlalchemy import text
from models import db, User
from utils.response import success_response, error_response
from datetime import datetime, timedelta
import logging

analytics_bp = Blueprint('analytics', __name__)
logger = logging.getLogger(__name__)


def get_current_user():
    """获取当前用户"""
    try:
        user_id = get_jwt_identity()
        return User.query.get(user_id)
    except Exception as e:
        logger.error(f"获取当前用户失败: {str(e)}")
        return None


@analytics_bp.route('/traffic/predict', methods=['GET'])
@jwt_required()
def predict_traffic():
    """
    预测未来访客流量
    
    GET /api/v1/analytics/traffic/predict?days=7
    
    查询参数:
        days (int): 预测天数，默认7天
    
    返回:
        list: 预测数据列表 [{ date, predicted_count, confidence }]
    """
    try:
        days = int(request.args.get('days', 7))
        location_id = request.args.get('location_id', None)
        
        # 调用存储过程进行预测
        result = db.session.execute(
            text("CALL sp_predict_visitor_traffic(:days, :location_id)"),
            {'days': days, 'location_id': location_id}
        )
        
        predictions = []
        for row in result:
            predictions.append({
                'location_id': int(row[0]) if row[0] else 0,
                'location_name': row[1],
                'date': row[2].strftime('%Y-%m-%d') if row[2] else None,
                'weekday': row[3],
                'predicted_count': int(row[4]) if row[4] else 0,
                'trend': row[5],
                'growth_rate': float(row[6]) if row[6] else 0.0
            })
        
        return success_response(data=predictions, message='预测成功')
    
    except Exception as e:
        logger.error(f"预测流量失败: {str(e)}")
        return error_response(message=f'预测失败: {str(e)}', code=500)


@analytics_bp.route('/location/<int:location_id>/trends', methods=['GET'])
@jwt_required()
def get_location_trends(location_id):
    """
    获取地点使用趋势分析
    
    GET /api/v1/analytics/location/{location_id}/trends?days=30
    
    路径参数:
        location_id (int): 地点ID
    
    查询参数:
        days (int): 分析天数，默认30天
    
    返回:
        dict: 趋势分析数据
    """
    try:
        days = int(request.args.get('days', 30))
        
        # 调用存储过程
        result = db.session.execute(
            text("CALL sp_analyze_location_trends(:location_id, :days)"),
            {'location_id': location_id, 'days': days}
        )
        
        trends = []
        for row in result:
            trends.append({
                'date': row[0].strftime('%Y-%m-%d') if row[0] else None,
                'reservation_count': int(row[1]) if row[1] else 0,
                'visitor_count': int(row[2]) if row[2] else 0,
                'utilization_rate': float(row[3]) if row[3] else 0.0
            })
        
        return success_response(data=trends, message='获取成功')
    
    except Exception as e:
        logger.error(f"获取地点趋势失败: {str(e)}")
        return error_response(message=f'获取失败: {str(e)}', code=500)


@analytics_bp.route('/recommendations', methods=['GET'])
@jwt_required()
def get_recommendations():
    """
    获取个性化地点推荐
    
    GET /api/v1/analytics/recommendations?limit=5
    
    查询参数:
        limit (int): 推荐数量，默认5个
    
    返回:
        list: 推荐地点列表
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='用户未登录', code=401)
        
        limit = int(request.args.get('limit', 5))
        
        # 调用存储过程
        result = db.session.execute(
            text("CALL sp_recommend_popular_locations(:user_id, :limit_num)"),
            {'user_id': user.user_id, 'limit_num': limit}
        )
        
        recommendations = []
        for row in result:
            recommendations.append({
                'location_id': int(row[0]) if row[0] else 0,
                'location_name': row[1],
                'location_name_en': row[2],
                'building': row[3],
                'building_en': row[4],
                'capacity': int(row[5]) if row[5] else 0,
                'total_reservations': int(row[6]) if row[6] else 0,
                'total_visitors': int(row[7]) if row[7] else 0,
                'user_visits': int(row[8]) if row[8] else 0,
                'score': float(row[9]) if row[9] else 0.0,
                'reason': row[10],
                'level': row[11]
            })
        
        return success_response(data=recommendations, message='获取成功')
    
    except Exception as e:
        logger.error(f"获取推荐失败: {str(e)}")
        return error_response(message=f'获取失败: {str(e)}', code=500)


@analytics_bp.route('/user/behavior', methods=['GET'])
@jwt_required()
def get_user_behavior():
    """
    获取用户行为分析
    
    GET /api/v1/analytics/user/behavior
    
    返回:
        dict: 用户行为统计数据
    """
    try:
        user = get_current_user()
        if not user:
            return error_response(message='用户未登录', code=401)
        
        # Query用户预约统计
        result = db.session.execute(text("""
            SELECT 
                COUNT(*) as total_reservations,
                COUNT(CASE WHEN status = 'approved' THEN 1 END) as approved_count,
                COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_count,
                COUNT(DISTINCT location_id) as unique_locations
            FROM Reservations
            WHERE user_id = :user_id
        """), {'user_id': user.user_id})
        
        row = result.fetchone()
        behavior_data = {
            'total_reservations': int(row[0]) if row[0] else 0,
            'approved_count': int(row[1]) if row[1] else 0,
            'completed_count': int(row[2]) if row[2] else 0,
            'unique_locations': int(row[3]) if row[3] else 0
        }
        
        return success_response(data=behavior_data, message='获取成功')
    
    except Exception as e:
        logger.error(f"获取用户行为失败: {str(e)}")
        return error_response(message=f'获取失败: {str(e)}', code=500)


@analytics_bp.route('/hotspots', methods=['GET'])
@jwt_required()
def get_hotspots():
    """
    获取热门地点排行
    
    GET /api/v1/analytics/hotspots?days=7&limit=10
    
    查询参数:
        days (int): 统计天数，默认7天
        limit (int): 返回数量，默认10个
    
    返回:
        list: 热门地点列表
    """
    try:
        days = int(request.args.get('days', 7))
        
        # 调用存储过程
        result = db.session.execute(
            text("CALL sp_get_realtime_hotspots(:days)"),
            {'days': days}
        )
        
        hotspots = []
        for row in result:
            hotspots.append({
                'location_id': int(row[0]) if row[0] else 0,
                'location_name': row[1],
                'location_name_en': row[2],
                'building': row[3],
                'building_en': row[4],
                'is_available': bool(row[5]) if row[5] is not None else True,
                'reservation_count': int(row[6]) if row[6] else 0,
                'visitor_count': int(row[7]) if row[7] else 0,
                'unique_visitors': int(row[8]) if row[8] else 0,
                'market_share': float(row[9]) if row[9] else 0.0,
                'hotness_level': row[10],
                'ranking': int(row[11]) if row[11] else 0
            })
        
        return success_response(data=hotspots, message='获取成功')
    
    except Exception as e:
        logger.error(f"获取热门地点失败: {str(e)}")
        return error_response(message=f'获取失败: {str(e)}', code=500)


@analytics_bp.route('/hotness/view', methods=['GET'])
@jwt_required()
def get_hotness_view():
    """
    获取地点热度视图（实时）
    
    GET /api/v1/analytics/hotness/view
    
    返回:
        list: 地点热度数据
    """
    try:
        # Query热度视图
        result = db.session.execute(text("""
            SELECT 
                location_id,
                location_name,
                total_reservations,
                total_visitors,
                avg_visitors_per_reservation,
                hotness_score
            FROM v_location_hotness
            ORDER BY hotness_score DESC
        """))
        
        hotness_data = []
        for row in result:
            hotness_data.append({
                'location_id': int(row[0]) if row[0] else 0,
                'location_name': row[1],
                'total_reservations': int(row[2]) if row[2] else 0,
                'total_visitors': int(row[3]) if row[3] else 0,
                'avg_visitors_per_reservation': float(row[4]) if row[4] else 0.0,
                'hotness_score': float(row[5]) if row[5] else 0.0
            })
        
        return success_response(data=hotness_data, message='获取成功')
    
    except Exception as e:
        logger.error(f"获取热度视图失败: {str(e)}")
        return error_response(message=f'获取失败: {str(e)}', code=500)


@analytics_bp.route('/checkin/stats', methods=['GET'])
@jwt_required()
def get_checkin_stats():
    """
    获取访客签到情况统计
    
    GET /api/v1/analytics/checkin/stats?days=7
    
    查询参数:
        days (int): 统计天数，默认7天
    
    返回:
        dict: 签到统计数据
    """
    try:
        days = int(request.args.get('days', 7))
        start_date = (datetime.now().date() - timedelta(days=days)).strftime('%Y-%m-%d')
        end_date = datetime.now().date().strftime('%Y-%m-%d')
        
        # Query签到统计
        result = db.session.execute(text("""
            SELECT 
                DATE(c.checkin_time) as checkin_date,
                COUNT(*) as checkin_count,
                COUNT(DISTINCT r.visitor_id) as unique_visitors,
                COUNT(DISTINCT r.location_id) as unique_locations,
                COALESCE(SUM(r.visitor_count), 0) as total_visitor_count
            FROM CheckIns c
            JOIN Reservations r ON c.reservation_id = r.reservation_id
            WHERE DATE(c.checkin_time) BETWEEN :start_date AND :end_date
            GROUP BY DATE(c.checkin_time)
            ORDER BY checkin_date DESC
        """), {'start_date': start_date, 'end_date': end_date})
        
        daily_stats = []
        total_checkins = 0
        total_unique_visitors = 0
        
        for row in result:
            checkin_count = int(row[1]) if row[1] else 0
            total_checkins += checkin_count
            
            daily_stats.append({
                'date': row[0].strftime('%Y-%m-%d') if row[0] else None,
                'checkin_count': checkin_count,
                'unique_visitors': int(row[2]) if row[2] else 0,
                'unique_locations': int(row[3]) if row[3] else 0,
                'total_visitor_count': int(row[4]) if row[4] else 0
            })
        
        # Query总体统计（指定时间范围）
        overall_result = db.session.execute(text("""
            SELECT 
                COUNT(*) as total_checkins,
                COUNT(DISTINCT r.visitor_id) as total_unique_visitors,
                COUNT(DISTINCT r.location_id) as total_unique_locations
            FROM CheckIns c
            JOIN Reservations r ON c.reservation_id = r.reservation_id
            WHERE DATE(c.checkin_time) BETWEEN :start_date AND :end_date
        """), {'start_date': start_date, 'end_date': end_date})
        
        overall_row = overall_result.fetchone()
        
        # Query历史总计（所有时间）
        historical_result = db.session.execute(text("""
            SELECT 
                COUNT(*) as total_checkins,
                COUNT(DISTINCT r.visitor_id) as total_unique_visitors,
                COUNT(DISTINCT r.location_id) as total_unique_locations
            FROM CheckIns c
            JOIN Reservations r ON c.reservation_id = r.reservation_id
        """))
        
        historical_row = historical_result.fetchone()
        
        # Query总预约数（指定日期范围内的所有已批准/已完成预约）
        total_reservations_result = db.session.execute(text("""
            SELECT COUNT(*) as total_completed_reservations
            FROM Reservations
            WHERE status IN ('approved', 'completed')
            AND visit_date BETWEEN :start_date AND :end_date
        """), {'start_date': start_date, 'end_date': end_date})
        
        total_reservations_row = total_reservations_result.fetchone()
        
        # Query地点签到排行
        location_result = db.session.execute(text("""
            SELECT 
                l.location_name,
                COUNT(*) as checkin_count,
                SUM(r.visitor_count) as total_visitors
            FROM CheckIns c
            JOIN Reservations r ON c.reservation_id = r.reservation_id
            JOIN Locations l ON r.location_id = l.location_id
            WHERE DATE(c.checkin_time) BETWEEN :start_date AND :end_date
            GROUP BY l.location_id, l.location_name
            ORDER BY checkin_count DESC
            LIMIT 10
        """), {'start_date': start_date, 'end_date': end_date})
        
        location_stats = []
        for row in location_result:
            location_stats.append({
                'location_name': row[0],
                'checkin_count': int(row[1]) if row[1] else 0,
                'total_visitors': int(row[2]) if row[2] else 0
            })
        
        stats_data = {
            'period_days': days,
            'total_checkins': int(overall_row[0]) if overall_row[0] else 0,
            'total_unique_visitors': int(overall_row[1]) if overall_row[1] else 0,
            'total_unique_locations': int(overall_row[2]) if overall_row[2] else 0,
            # 历史总计（所有时间）
            'historical_total_checkins': int(historical_row[0]) if historical_row[0] else 0,
            'historical_total_unique_visitors': int(historical_row[1]) if historical_row[1] else 0,
            'historical_total_unique_locations': int(historical_row[2]) if historical_row[2] else 0,
            # 总预约数
            'total_reservations': int(total_reservations_row[0]) if total_reservations_row[0] else 0,
            'daily_stats': daily_stats,
            'location_stats': location_stats
        }
        
        return success_response(data=stats_data, message='获取成功')
    
    except Exception as e:
        logger.error(f"获取签到统计失败: {str(e)}")
        return error_response(message=f'获取失败: {str(e)}', code=500)

