"""
Database Performance Monitoring Tool
Monitors slow queries and database connection status
"""
import time
import logging
from sqlalchemy import event
from sqlalchemy.engine import Engine
from flask import g, request

logger = logging.getLogger(__name__)


class DatabaseMonitor:
    """Database monitor"""
    
    def __init__(self, app=None):
        self.app = app
        if app is not None:
            self.init_app(app)
    
    def init_app(self, app):
        """Initialize monitoring"""
        self.slow_query_threshold = app.config.get('SLOW_DB_QUERY_TIME', 0.5)
        self.enable_query_logging = app.config.get('SQLALCHEMY_RECORD_QUERIES', False)
        
        if self.enable_query_logging:
            self.setup_query_monitoring()
        
        logger.info(f"Database monitoring started, slow query threshold: {self.slow_query_threshold}s")
    
    def setup_query_monitoring(self):
        """Setup query monitoring"""
        
        @event.listens_for(Engine, "before_cursor_execute")
        def before_cursor_execute(conn, cursor, statement, parameters, context, executemany):
            """Record time before query"""
            conn.info.setdefault('query_start_time', []).append(time.time())
            
            # Log all queries in debug mode
            if logger.isEnabledFor(logging.DEBUG):
                logger.debug(f"Executing SQL: {statement}")
                logger.debug(f"Parameters: {parameters}")
        
        @event.listens_for(Engine, "after_cursor_execute")
        def after_cursor_execute(conn, cursor, statement, parameters, context, executemany):
            """Calculate execution time after query"""
            total_time = time.time() - conn.info['query_start_time'].pop(-1)
            
            # Log slow queries
            if total_time > self.slow_query_threshold:
                logger.warning(
                    f"⚠️ Slow query detected (duration: {total_time:.3f}s)\n"
                    f"SQL: {statement}\n"
                    f"Parameters: {parameters}\n"
                    f"Suggestion: Check indexes or optimize query"
                )
                
                # Store slow query info in request context (optional)
                if hasattr(g, 'slow_queries'):
                    g.slow_queries.append({
                        'duration': total_time,
                        'statement': statement,
                        'parameters': parameters
                    })
            
            # Log normal queries (INFO level)
            elif total_time > self.slow_query_threshold / 2:
                logger.info(f"Query duration: {total_time:.3f}s - {statement[:100]}...")


class QueryAnalyzer:
    """Query analyzer"""
    
    @staticmethod
    def get_query_stats():
        """Get query statistics for current request"""
        if hasattr(g, 'slow_queries'):
            return {
                'slow_query_count': len(g.slow_queries),
                'slow_queries': g.slow_queries
            }
        return {'slow_query_count': 0, 'slow_queries': []}
    
    @staticmethod
    def analyze_query_plan(query):
        """Analyze query execution plan (MySQL EXPLAIN)"""
        from models import db
        
        try:
            # Get query SQL statement
            sql = str(query.statement.compile(
                dialect=db.engine.dialect,
                compile_kwargs={"literal_binds": True}
            ))
            
            # Execute EXPLAIN
            result = db.session.execute(f"EXPLAIN {sql}")
            explain_data = [dict(row) for row in result]
            
            # Analyze results
            analysis = {
                'query': sql,
                'explain': explain_data,
                'warnings': []
            }
            
            for row in explain_data:
                # Check if index is used
                if row.get('key') is None:
                    analysis['warnings'].append('No index used, may cause full table scan')
                
                # Check row count
                if row.get('rows', 0) > 10000:
                    analysis['warnings'].append(f'Too many rows scanned: {row.get("rows")} rows')
                
                # Check Extra field
                extra = row.get('Extra', '')
                if 'Using filesort' in extra:
                    analysis['warnings'].append('Using filesort, consider adding index')
                if 'Using temporary' in extra:
                    analysis['warnings'].append('Using temporary table, may affect performance')
            
            return analysis
            
        except Exception as e:
            logger.error(f"Query plan analysis failed: {str(e)}")
            return {'error': str(e)}


class ConnectionPoolMonitor:
    """Connection pool monitor"""
    
    @staticmethod
    def get_pool_status(engine):
        """Get connection pool status"""
        pool = engine.pool
        
        return {
            'pool_size': pool.size(),
            'checked_in_connections': pool.checkedin(),
            'checked_out_connections': pool.checkedout(),
            'overflow': pool.overflow(),
            'total_connections': pool.size() + pool.overflow(),
            'status': 'healthy' if pool.checkedin() > 0 else 'warning'
        }
    
    @staticmethod
    def log_pool_status(engine):
        """Log connection pool status"""
        status = ConnectionPoolMonitor.get_pool_status(engine)
        
        logger.info(
            f"Connection pool status: "
            f"total={status['total_connections']}, "
            f"active={status['checked_out_connections']}, "
            f"idle={status['checked_in_connections']}, "
            f"overflow={status['overflow']}"
        )
        
        # Warn if idle connections are less than 2
        if status['checked_in_connections'] < 2:
            logger.warning("⚠️ Insufficient idle connections in pool, consider increasing POOL_SIZE")
        
        return status


def init_monitoring(app):
    """Initialize all monitoring features"""
    monitor = DatabaseMonitor(app)
    
    @app.before_request
    def before_request():
        """Initialize before request starts"""
        g.slow_queries = []
        g.request_start_time = time.time()
    
    @app.after_request
    def after_request(response):
        """Log statistics after request ends"""
        if hasattr(g, 'request_start_time'):
            total_time = time.time() - g.request_start_time
            
            if total_time > 1.0:  # Request total time exceeds 1 second
                logger.warning(
                    f"⚠️ Slow request: {total_time:.3f}s - {request.method} {request.path}"
                )
            
            # Add response header if there are slow queries (for debugging)
            if hasattr(g, 'slow_queries') and len(g.slow_queries) > 0:
                response.headers['X-Slow-Queries'] = str(len(g.slow_queries))
        
        return response
    
    return monitor

