"""
Unified Response Format Utility
"""
from flask import jsonify
from datetime import datetime


def success_response(data=None, message='Success', code=200):
    """
    Success response
    
    Args:
        data: Response data
        message: Response message
        code: HTTP status code
    
    Returns:
        Flask Response object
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
    Error response
    
    Args:
        message: Error message
        code: HTTP status code
        error_code: Business error code
        details: Error details
    
    Returns:
        Flask Response object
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
    Paginated response
    
    Args:
        items: Data list
        total: Total count
        page: Current page number
        limit: Items per page
        message: Response message
    
    Returns:
        Flask Response object
    """
    data = {
        'total': total,
        'page': page,
        'limit': limit,
        'items': items,
        'total_pages': (total + limit - 1) // limit if limit > 0 else 0
    }
    
    return success_response(data=data, message=message)

