"""
CUHK(SZ) 访客管理系统 - Flask应用主文件
"""
from flask import Flask, jsonify
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from config import get_config
from models import db
from utils.response import success_response, error_response
from utils.db_monitor import init_monitoring
import logging
from logging.handlers import RotatingFileHandler
import os


def create_app(config_name=None):
    """应用工厂函数"""
    
    app = Flask(__name__)
    
    # 加载配置
    app.config.from_object(get_config(config_name))
    
    # 初始化扩展
    db.init_app(app)
    CORS(app, origins=app.config['CORS_ORIGINS'])
    jwt = JWTManager(app)
    
    # 配置日志
    setup_logging(app)
    
    # 初始化数据库监控（性能优化）
    init_monitoring(app)
    app.logger.info("✅ 数据库性能监控已启动")
    
    # 注册蓝图
    register_blueprints(app)
    
    # 注册错误处理器
    register_error_handlers(app)
    
    # JWT错误处理
    @jwt.expired_token_loader
    def expired_token_callback(jwt_header, jwt_payload):
        return error_response(
            message='Token已过期，请重新登录',
            code=401,
            error_code='AUTH_002'
        )
    
    @jwt.invalid_token_loader
    def invalid_token_callback(error):
        return error_response(
            message='Token无效',
            code=401,
            error_code='AUTH_002'
        )
    
    @jwt.unauthorized_loader
    def unauthorized_callback(error):
        return error_response(
            message='缺少认证Token',
            code=401,
            error_code='AUTH_002'
        )
    
    # 健康检查接口
    @app.route('/health')
    def health_check():
        """健康检查"""
        return success_response(data={'status': 'healthy'})
    
    # API根路径
    @app.route('/api/v1')
    def api_root():
        """API根路径"""
        return success_response(
            message='CUHK(SZ) 访客管理系统 API',
            data={
                'version': '1.0',
                'endpoints': {
                    'auth': '/api/v1/auth',
                    'users': '/api/v1/users',
                    'reservations': '/api/v1/reservations',
                    'locations': '/api/v1/locations',
                    'notifications': '/api/v1/notifications',
                    'admin': '/api/v1/admin'
                }
            }
        )
    
    return app


def register_blueprints(app):
    """注册蓝图"""
    from routes.auth import auth_bp
    from routes.users import users_bp
    from routes.reservations import reservations_bp
    from routes.locations import locations_bp
    from routes.notifications import notifications_bp
    from routes.admin import admin_bp
    from routes.checkin import checkin_bp
    from routes.blacklist import blacklist_bp
    from routes.analytics import analytics_bp
    
    app.register_blueprint(auth_bp, url_prefix='/api/v1/auth')
    app.register_blueprint(users_bp, url_prefix='/api/v1/users')
    app.register_blueprint(reservations_bp, url_prefix='/api/v1/reservations')
    app.register_blueprint(locations_bp, url_prefix='/api/v1/locations')
    app.register_blueprint(notifications_bp, url_prefix='/api/v1/notifications')
    app.register_blueprint(admin_bp, url_prefix='/api/v1/admin')
    app.register_blueprint(checkin_bp, url_prefix='/api/v1/checkin')
    app.register_blueprint(blacklist_bp, url_prefix='/api/v1/blacklist')
    app.register_blueprint(analytics_bp, url_prefix='/api/v1/analytics')


def register_error_handlers(app):
    """注册错误处理器"""
    
    @app.errorhandler(400)
    def bad_request(error):
        return error_response(message='请求参数错误', code=400)
    
    @app.errorhandler(404)
    def not_found(error):
        return error_response(message='资源不存在', code=404)
    
    @app.errorhandler(500)
    def internal_error(error):
        app.logger.error(f'Internal error: {error}')
        return error_response(message='服务器内部错误', code=500)
    
    @app.errorhandler(Exception)
    def handle_exception(error):
        app.logger.error(f'Unhandled exception: {error}', exc_info=True)
        return error_response(message='服务器错误', code=500)


def setup_logging(app):
    """配置日志"""
    if not app.debug:
        # 创建日志目录
        if not os.path.exists('logs'):
            os.mkdir('logs')
        
        # 文件日志
        file_handler = RotatingFileHandler(
            app.config['LOG_FILE'],
            maxBytes=10240000,  # 10MB
            backupCount=10
        )
        file_handler.setFormatter(logging.Formatter(
            '%(asctime)s %(levelname)s: %(message)s [in %(pathname)s:%(lineno)d]'
        ))
        file_handler.setLevel(getattr(logging, app.config['LOG_LEVEL']))
        app.logger.addHandler(file_handler)
        
        app.logger.setLevel(getattr(logging, app.config['LOG_LEVEL']))
        app.logger.info('访客管理系统启动')


if __name__ == '__main__':
    app = create_app()
    app.run(
        host=os.getenv('HOST', '0.0.0.0'),
        port=int(os.getenv('PORT', 5001)),  # 改为5001避免macOS AirPlay占用5000端口
        debug=app.config['DEBUG']
    )

