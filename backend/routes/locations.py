"""
Location Management Routes
"""
from flask import Blueprint, request
from flask_jwt_extended import jwt_required, get_jwt_identity
from models import db, Location, User, UserRole
from utils.response import success_response, error_response
from utils.auth import role_required
from pydantic import BaseModel, Field
from typing import Optional
from datetime import time

locations_bp = Blueprint('locations', __name__)


class UpdateLocationRequest(BaseModel):
    """更新地点请求模型"""
    location_name: Optional[str] = None
    building: Optional[str] = None
    floor: Optional[str] = None
    capacity: Optional[int] = None
    description: Optional[str] = None
    category: Optional[str] = None
    opening_time: Optional[str] = None
    closing_time: Optional[str] = None
    is_available: Optional[bool] = None


@locations_bp.route('', methods=['GET'])
def get_locations():
    """
    Get location list
    
    GET /api/v1/locations?available=true
    """
    try:
        # Get查询参数
        available = request.args.get('available')
        
        # Build查询
        query = Location.query
        
        if available:
            is_available = available.lower() == 'true'
            query = query.filter_by(is_available=is_available)
        
        # Query所有地点
        locations = query.all()
        
        # Convert为字典
        data = [location.to_dict() for location in locations]
        
        return success_response(data=data)
        
    except Exception as e:
        return error_response(
            message=f'获取地点列表失败: {str(e)}',
            code=500
        )


@locations_bp.route('/<int:location_id>', methods=['GET'])
def get_location(location_id):
    """
    获取地点详情
    
    GET /api/v1/locations/{location_id}
    """
    try:
        location = Location.query.get(location_id)
        
        if not location:
            return error_response(
                message='Location not found',
                code=404,
                error_code='LOC_001'
            )
        
        return success_response(data=location.to_dict())
        
    except Exception as e:
        return error_response(
            message=f'获取地点详情失败: {str(e)}',
            code=500
        )


@locations_bp.route('/<int:location_id>', methods=['PUT'])
@jwt_required()
@role_required(UserRole.ADMIN)
def update_location(location_id):
    """
    Update location信息（仅管理员）
    
    PUT /api/v1/locations/{location_id}
    """
    try:
        # Get地点
        location = Location.query.get(location_id)
        
        if not location:
            return error_response(
                message='Location not found',
                code=404,
                error_code='LOC_001'
            )
        
        # Parse请求数据
        data = request.get_json()
        req = UpdateLocationRequest(**data)
        
        # Update字段（仅更新提供的字段）
        if req.location_name is not None:
            location.location_name = req.location_name
        if req.building is not None:
            location.building = req.building
        if req.floor is not None:
            location.floor = req.floor
        if req.capacity is not None:
            location.capacity = req.capacity
        if req.description is not None:
            location.description = req.description
        if req.category is not None:
            location.category = req.category
        if req.is_available is not None:
            location.is_available = req.is_available
        
        # Process时间字段
        if req.opening_time is not None:
            if req.opening_time:
                # Parse时间字符串 "HH:MM:SS" 或 "HH:MM"
                try:
                    time_parts = req.opening_time.split(':')
                    location.opening_time = time(
                        int(time_parts[0]),
                        int(time_parts[1]),
                        int(time_parts[2]) if len(time_parts) > 2 else 0
                    )
                except (ValueError, IndexError) as e:
                    return error_response(
                        message=f'开放时间格式错误: {str(e)}',
                        code=400
                    )
            else:
                location.opening_time = None
                
        if req.closing_time is not None:
            if req.closing_time:
                try:
                    time_parts = req.closing_time.split(':')
                    location.closing_time = time(
                        int(time_parts[0]),
                        int(time_parts[1]),
                        int(time_parts[2]) if len(time_parts) > 2 else 0
                    )
                except (ValueError, IndexError) as e:
                    return error_response(
                        message=f'关闭时间格式错误: {str(e)}',
                        code=400
                    )
            else:
                location.closing_time = None
        
        # 保存更改
        db.session.commit()
        
        return success_response(
            data=location.to_dict(),
            message='地点信息更新成功'
        )
        
    except Exception as e:
        db.session.rollback()
        return error_response(
            message=f'更新地点信息失败: {str(e)}',
            code=500
        )

