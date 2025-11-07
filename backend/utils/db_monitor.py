"""
数据库性能监控工具
用于监控慢查询和数据库连接状态
"""
import time
import logging
from sqlalchemy import event
from sqlalchemy.engine import Engine
from flask import g, request

logger = logging.getLogger(__name__)


class DatabaseMonitor:
    """数据库监控器"""
    
    def __init__(self, app=None):
        self.app = app
        if app is not None:
            self.init_app(app)
    
    def init_app(self, app):
        """初始化监控"""
        self.slow_query_threshold = app.config.get('SLOW_DB_QUERY_TIME', 0.5)
        self.enable_query_logging = app.config.get('SQLALCHEMY_RECORD_QUERIES', False)
        
        if self.enable_query_logging:
            self.setup_query_monitoring()
        
        logger.info(f"数据库监控已启动，慢查询阈值: {self.slow_query_threshold}秒")
    
    def setup_query_monitoring(self):
        """设置查询监控"""
        
        @event.listens_for(Engine, "before_cursor_execute")
        def before_cursor_execute(conn, cursor, statement, parameters, context, executemany):
            """查询前记录时间"""
            conn.info.setdefault('query_start_time', []).append(time.time())
            
            # 在调试模式下记录所有查询
            if logger.isEnabledFor(logging.DEBUG):
                logger.debug(f"执行SQL: {statement}")
                logger.debug(f"参数: {parameters}")
        
        @event.listens_for(Engine, "after_cursor_execute")
        def after_cursor_execute(conn, cursor, statement, parameters, context, executemany):
            """查询后计算执行时间"""
            total_time = time.time() - conn.info['query_start_time'].pop(-1)
            
            # 记录慢查询
            if total_time > self.slow_query_threshold:
                logger.warning(
                    f"⚠️ 慢查询检测 (耗时: {total_time:.3f}秒)\n"
                    f"SQL: {statement}\n"
                    f"参数: {parameters}\n"
                    f"建议: 检查索引或优化查询"
                )
                
                # 将慢查询信息存储到请求上下文（可选）
                if hasattr(g, 'slow_queries'):
                    g.slow_queries.append({
                        'duration': total_time,
                        'statement': statement,
                        'parameters': parameters
                    })
            
            # 记录正常查询（INFO级别）
            elif total_time > self.slow_query_threshold / 2:
                logger.info(f"查询耗时: {total_time:.3f}秒 - {statement[:100]}...")


class QueryAnalyzer:
    """查询分析器"""
    
    @staticmethod
    def get_query_stats():
        """获取当前请求的查询统计"""
        if hasattr(g, 'slow_queries'):
            return {
                'slow_query_count': len(g.slow_queries),
                'slow_queries': g.slow_queries
            }
        return {'slow_query_count': 0, 'slow_queries': []}
    
    @staticmethod
    def analyze_query_plan(query):
        """分析查询执行计划（MySQL EXPLAIN）"""
        from models import db
        
        try:
            # 获取查询的SQL语句
            sql = str(query.statement.compile(
                dialect=db.engine.dialect,
                compile_kwargs={"literal_binds": True}
            ))
            
            # 执行EXPLAIN
            result = db.session.execute(f"EXPLAIN {sql}")
            explain_data = [dict(row) for row in result]
            
            # 分析结果
            analysis = {
                'query': sql,
                'explain': explain_data,
                'warnings': []
            }
            
            for row in explain_data:
                # 检查是否使用了索引
                if row.get('key') is None:
                    analysis['warnings'].append('未使用索引，可能导致全表扫描')
                
                # 检查扫描行数
                if row.get('rows', 0) > 10000:
                    analysis['warnings'].append(f'扫描行数过多: {row.get("rows")} 行')
                
                # 检查Extra字段
                extra = row.get('Extra', '')
                if 'Using filesort' in extra:
                    analysis['warnings'].append('使用了文件排序，考虑添加索引')
                if 'Using temporary' in extra:
                    analysis['warnings'].append('使用了临时表，可能影响性能')
            
            return analysis
            
        except Exception as e:
            logger.error(f"查询计划分析失败: {str(e)}")
            return {'error': str(e)}


class ConnectionPoolMonitor:
    """连接池监控器"""
    
    @staticmethod
    def get_pool_status(engine):
        """获取连接池状态"""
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
        """记录连接池状态"""
        status = ConnectionPoolMonitor.get_pool_status(engine)
        
        logger.info(
            f"连接池状态: "
            f"总连接={status['total_connections']}, "
            f"活跃={status['checked_out_connections']}, "
            f"空闲={status['checked_in_connections']}, "
            f"溢出={status['overflow']}"
        )
        
        # 如果空闲连接少于2个，发出警告
        if status['checked_in_connections'] < 2:
            logger.warning("⚠️ 连接池空闲连接不足，考虑增加POOL_SIZE")
        
        return status


def init_monitoring(app):
    """初始化所有监控功能"""
    monitor = DatabaseMonitor(app)
    
    @app.before_request
    def before_request():
        """请求开始前初始化"""
        g.slow_queries = []
        g.request_start_time = time.time()
    
    @app.after_request
    def after_request(response):
        """请求结束后记录统计"""
        if hasattr(g, 'request_start_time'):
            total_time = time.time() - g.request_start_time
            
            if total_time > 1.0:  # 请求总时间超过1秒
                logger.warning(
                    f"⚠️ 慢请求: {total_time:.3f}秒 - {request.method} {request.path}"
                )
            
            # 如果有慢查询，添加响应头（调试用）
            if hasattr(g, 'slow_queries') and len(g.slow_queries) > 0:
                response.headers['X-Slow-Queries'] = str(len(g.slow_queries))
        
        return response
    
    return monitor

