"""
统一响应格式工具
"""
from flask import jsonify
from datetime import datetime


def success_response(data=None, message='Success', code=200):
    """
    成功响应
    
    Args:
        data: 响应数据
        message: 响应消息
        code: HTTP状态码
    
    Returns:
        Flask Response对象
    """
    response = {
        'code': code,
        'message': message,
        'timestamp': datetime.utcnow().isoformat() + 'Z'
    }
    
    if data is not None:
        response['data'] = data
    
    return jsonify(response), code


def error_response(message='Error', code=400, error_code=None, details=None):
    """
    错误响应
    
    Args:
        message: 错误消息
        code: HTTP状态码
        error_code: 业务错误码
        details: 错误详情
    
    Returns:
        Flask Response对象
    """
    response = {
        'code': code,
        'message': message,
        'timestamp': datetime.utcnow().isoformat() + 'Z'
    }
    
    if error_code:
        response['error_code'] = error_code
    
    if details:
        response['error'] = details
    
    return jsonify(response), code


def paginated_response(items, total, page, limit, message='Success'):
    """
    分页响应
    
    Args:
        items: 数据列表
        total: 总数
        page: 当前页码
        limit: 每页数量
        message: 响应消息
    
    Returns:
        Flask Response对象
    """
    data = {
        'total': total,
        'page': page,
        'limit': limit,
        'items': items,
        'total_pages': (total + limit - 1) // limit if limit > 0 else 0
    }
    
    return success_response(data=data, message=message)

