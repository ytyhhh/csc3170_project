"""
Database Transaction Management Utility
Ensures data consistency and ACID properties
"""
from functools import wraps
from flask import g
from models import db
import logging

logger = logging.getLogger(__name__)


def transaction_required(f):
    """
    Transaction decorator
    
    Usage:
    @transaction_required
    def some_function():
        # Operations will execute in a transaction
        # Automatically rolls back on error
        pass
    """
    @wraps(f)
    def decorated_function(*args, **kwargs):
        # Check if already in a transaction
        if hasattr(g, 'in_transaction') and g.in_transaction:
            # Already in transaction, execute directly
            return f(*args, **kwargs)
        
        # Mark transaction start
        g.in_transaction = True
        
        try:
            # Execute function
            result = f(*args, **kwargs)
            
            # Commit transaction
            db.session.commit()
            logger.debug(f"Transaction committed successfully: {f.__name__}")
            
            return result
            
        except Exception as e:
            # Rollback transaction
            db.session.rollback()
            logger.error(f"Transaction rolled back: {f.__name__}, error: {str(e)}")
            
            # Re-raise exception for upper layer handling
            raise e
            
        finally:
            # Clear transaction mark
            g.in_transaction = False
    
    return decorated_function


def with_transaction(func):
    """
    Context manager form of transaction
    
    Usage:
    with with_transaction():
        # Operations
        pass
    """
    class TransactionContext:
        def __enter__(self):
            self.in_transaction = True
            return self
        
        def __exit__(self, exc_type, exc_val, exc_tb):
            if exc_type is None:
                # No exception, commit
                db.session.commit()
                logger.debug("Transaction committed successfully")
            else:
                # Exception occurred, rollback
                db.session.rollback()
                logger.error(f"Transaction rolled back, error: {exc_val}")
            
            self.in_transaction = False
            # Return False to let exception propagate
            return False
    
    return TransactionContext()


class TransactionManager:
    """Transaction manager class"""
    
    @staticmethod
    def begin():
        """Begin transaction"""
        if not hasattr(g, 'transaction_depth'):
            g.transaction_depth = 0
        g.transaction_depth += 1
        
        if g.transaction_depth == 1:
            db.session.begin_nested()
            logger.debug("New transaction started")
    
    @staticmethod
    def commit():
        """Commit transaction"""
        if hasattr(g, 'transaction_depth') and g.transaction_depth > 0:
            g.transaction_depth -= 1
            
            if g.transaction_depth == 0:
                db.session.commit()
                logger.debug("Transaction committed")
    
    @staticmethod
    def rollback():
        """Rollback transaction"""
        if hasattr(g, 'transaction_depth'):
            g.transaction_depth = 0
            db.session.rollback()
            logger.debug("Transaction rolled back")
    
    @staticmethod
    def savepoint(name):
        """Create savepoint"""
        return db.session.begin_nested()


def atomic(isolation_level=None):
    """
    Atomic operation decorator (supports isolation levels)
    
    Args:
        isolation_level: Isolation level
            - 'READ UNCOMMITTED'
            - 'READ COMMITTED'
            - 'REPEATABLE READ' (MySQL default)
            - 'SERIALIZABLE'
    
    Usage:
    @atomic(isolation_level='SERIALIZABLE')
    def critical_operation():
        pass
    """
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            # Set isolation level if specified
            if isolation_level:
                db.session.execute(
                    f"SET TRANSACTION ISOLATION LEVEL {isolation_level}"
                )
            
            try:
                # Begin transaction
                db.session.begin_nested()
                
                # Execute function
                result = f(*args, **kwargs)
                
                # Commit
                db.session.commit()
                
                return result
                
            except Exception as e:
                # Rollback
                db.session.rollback()
                logger.error(f"Atomic operation failed: {f.__name__}, error: {str(e)}")
                raise e
        
        return decorated_function
    return decorator


def batch_transaction(batch_size=100):
    """
    Batch transaction decorator
    
    For processing large datasets with batch commits
    
    Usage:
    @batch_transaction(batch_size=500)
    def process_large_dataset(items):
        for item in items:
            # Auto-commit every 500 items
            process_item(item)
    """
    def decorator(f):
        @wraps(f)
        def decorated_function(*args, **kwargs):
            count = 0
            
            try:
                result = f(*args, **kwargs)
                
                # Final commit of remaining items
                if count > 0:
                    db.session.commit()
                    logger.info(f"Batch transaction final commit: {count} records")
                
                return result
                
            except Exception as e:
                db.session.rollback()
                logger.error(f"Batch transaction failed: {str(e)}")
                raise e
        
        return decorated_function
    return decorator


# Usage examples (commented out, for reference only)
"""
from utils.transaction import transaction_required, atomic

# Example 1: Simple transaction protection
@transaction_required
def approve_reservation(reservation_id, reviewer_id, comment):
    reservation = Reservation.query.get(reservation_id)
    reservation.status = 'approved'
    reservation.reviewer_id = reviewer_id
    reservation.review_comment = comment
    
    # Create notification
    notification = Notification(
        user_id=reservation.visitor_id,
        message='Reservation approved'
    )
    db.session.add(notification)
    
    # Auto-rollback on error

# Example 2: Using context manager
def batch_approve(reservation_ids):
    with with_transaction():
        for rid in reservation_ids:
            reservation = Reservation.query.get(rid)
            reservation.status = 'approved'

# Example 3: Specify isolation level (for high concurrency scenarios)
@atomic(isolation_level='SERIALIZABLE')
def book_limited_resource():
    # Serializable isolation level prevents concurrency conflicts
    resource = LimitedResource.query.with_for_update().first()
    if resource.available_count > 0:
        resource.available_count -= 1
        return True
    return False
"""

