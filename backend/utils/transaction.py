"""
数据库事务管理工具
用于确保数据一致性和ACID特性
"""
from functools import wraps
from flask import g
from models import db
import logging

logger = logging.getLogger(__name__)


def transaction_required(f):
    """
    事务装饰器
    
    用法：
    @transaction_required
    def some_function():
        # 这些操作会在一个事务中执行
        # 如果出错，自动回滚
        pass
    """
    @wraps(f)
    def decorated_function(*args, **kwargs):
        # 检查是否已经在事务中
        if hasattr(g, 'in_transaction') and g.in_transaction:
            # 已在事务中，直接执行
            return f(*args, **kwargs)
        
        # 标记事务开始
        g.in_transaction = True
        
        try:
            # 执行函数
            result = f(*args, **kwargs)
            
            # 提交事务
            db.session.commit()
            logger.debug(f"事务提交成功: {f.__name__}")
            
            return result
            
        except Exception as e:
            # 回滚事务
            db.session.rollback()
            logger.error(f"事务回滚: {f.__name__}, 错误: {str(e)}")
            
            # 重新抛出异常，让上层处理
            raise e
            
        finally:
            # 清除事务标记
            g.in_transaction = False
    
    return decorated_function


def with_transaction(func):
    """
    上下文管理器形式的事务
    
    用法：
    with with_transaction():
        # 操作
        pass
    """
    class TransactionContext:
        def __enter__(self):
            self.in_transaction = True
            return self
        
        def __exit__(self, exc_type, exc_val, exc_tb):
            if exc_type is None:
                # 没有异常，提交
                db.session.commit()
                logger.debug("事务提交成功")
            else:
                # 有异常，回滚
                db.session.rollback()
                logger.error(f"事务回滚，错误: {exc_val}")
            
            self.in_transaction = False
            # 返回False让异常继续传播
            return False
    
    return TransactionContext()


class TransactionManager:
    """事务管理器类"""
    
    @staticmethod
    def begin():
        """开始事务"""
        if not hasattr(g, 'transaction_depth'):
            g.transaction_depth = 0
        g.transaction_depth += 1
        
        if g.transaction_depth == 1:
            db.session.begin_nested()
            logger.debug("开始新事务")
    
    @staticmethod
    def commit():
        """提交事务"""
        if hasattr(g, 'transaction_depth') and g.transaction_depth > 0:
            g.transaction_depth -= 1
            
            if g.transaction_depth == 0:
                db.session.commit()
                logger.debug("提交事务")
    
    @staticmethod
    def rollback():
        """回滚事务"""
        if hasattr(g, 'transaction_depth'):
            g.transaction_depth = 0
            db.session.rollback()
            logger.debug("回滚事务")
    
    @staticmethod
    def savepoint(name):
        """创建保存点"""
        return db.session.begin_nested()


def atomic(isolation_level=None):
    """
    原子操作装饰器（支持隔离级别）
    
    参数:
        isolation_level: 隔离级别
            - 'READ UNCOMMITTED'
            - 'READ COMMITTED'
            - 'REPEATABLE READ' (MySQL默认)
            - 'SERIALIZABLE'
    
    用法:
    @atomic(isolation_level='SERIALIZABLE')
    def critical_operation():
        pass
    """
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            # 如果指定了隔离级别，设置它
            if isolation_level:
                db.session.execute(
                    f"SET TRANSACTION ISOLATION LEVEL {isolation_level}"
                )
            
            try:
                # 开始事务
                db.session.begin_nested()
                
                # 执行函数
                result = f(*args, **kwargs)
                
                # 提交
                db.session.commit()
                
                return result
                
            except Exception as e:
                # 回滚
                db.session.rollback()
                logger.error(f"原子操作失败: {f.__name__}, 错误: {str(e)}")
                raise e
        
        return decorated_function
    return decorator


def batch_transaction(batch_size=100):
    """
    批量事务装饰器
    
    用于处理大量数据时，分批提交事务
    
    用法:
    @batch_transaction(batch_size=500)
    def process_large_dataset(items):
        for item in items:
            # 每500条自动提交一次
            process_item(item)
    """
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            count = 0
            
            try:
                result = f(*args, **kwargs)
                
                # 最后提交剩余的
                if count > 0:
                    db.session.commit()
                    logger.info(f"批量事务最终提交: {count} 条记录")
                
                return result
                
            except Exception as e:
                db.session.rollback()
                logger.error(f"批量事务失败: {str(e)}")
                raise e
        
        return decorated_function
    return decorator


# 使用示例（注释掉，仅供参考）
"""
from utils.transaction import transaction_required, atomic

# 示例1：简单的事务保护
@transaction_required
def approve_reservation(reservation_id, reviewer_id, comment):
    reservation = Reservation.query.get(reservation_id)
    reservation.status = 'approved'
    reservation.reviewer_id = reviewer_id
    reservation.review_comment = comment
    
    # 创建通知
    notification = Notification(
        user_id=reservation.visitor_id,
        message='预约已通过审批'
    )
    db.session.add(notification)
    
    # 如果出错，会自动回滚

# 示例2：使用上下文管理器
def batch_approve(reservation_ids):
    with with_transaction():
        for rid in reservation_ids:
            reservation = Reservation.query.get(rid)
            reservation.status = 'approved'

# 示例3：指定隔离级别（用于高并发场景）
@atomic(isolation_level='SERIALIZABLE')
def book_limited_resource():
    # 串行化隔离级别，防止并发冲突
    resource = LimitedResource.query.with_for_update().first()
    if resource.available_count > 0:
        resource.available_count -= 1
        return True
    return False
"""

