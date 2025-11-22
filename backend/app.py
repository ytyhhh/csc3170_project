"""
CUHK(SZ) Visitor Management System - Flask Application Main File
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
    """Application factory function"""
    
    app = Flask(__name__)
    
    # Load configuration
    app.config.from_object(get_config(config_name))
    
    # Initialize extensions
    db.init_app(app)
    CORS(app, origins=app.config['CORS_ORIGINS'])
    jwt = JWTManager(app)
    
    # Configure logging
    setup_logging(app)
    
    # Initialize database monitoring (performance optimization)
    init_monitoring(app)
    app.logger.info("✅ Database performance monitoring started")
    
    # Register blueprints
    register_blueprints(app)
    
    # Register error handlers
    register_error_handlers(app)
    
    # JWT error handling
    @jwt.expired_token_loader
    def expired_token_callback(jwt_header, jwt_payload):
        return error_response(
            message='Token expired, please login again',
            code=401,
            error_code='AUTH_002'
        )
    
    @jwt.invalid_token_loader
    def invalid_token_callback(error):
        return error_response(
            message='Invalid token',
            code=401,
            error_code='AUTH_002'
        )
    
    @jwt.unauthorized_loader
    def unauthorized_callback(error):
        return error_response(
            message='Missing authentication token',
            code=401,
            error_code='AUTH_002'
        )
    
    # Health check endpoint
    @app.route('/health')
    def health_check():
        """Health check endpoint"""
        return success_response(data={'status': 'healthy'})
    
    # API root path
    @app.route('/api/v1')
    def api_root():
        """API root endpoint"""
        return success_response(
            message='CUHK(SZ) Visitor Management System API',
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
    """Register blueprints"""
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
    """Register error handlers"""
    
    @app.errorhandler(400)
    def bad_request(error):
        return error_response(message='Bad request', code=400)
    
    @app.errorhandler(404)
    def not_found(error):
        return error_response(message='Resource not found', code=404)
    
    @app.errorhandler(500)
    def internal_error(error):
        app.logger.error(f'Internal error: {error}')
        return error_response(message='Internal server error', code=500)
    
    @app.errorhandler(Exception)
    def handle_exception(error):
        app.logger.error(f'Unhandled exception: {error}', exc_info=True)
        return error_response(message='Server error', code=500)


def setup_logging(app):
    """Configure logging"""
    if not app.debug:
        # Create logs directory
        if not os.path.exists('logs'):
            os.mkdir('logs')
        
        # File logging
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
        app.logger.info('Visitor Management System started')


if __name__ == '__main__':
    app = create_app()
    app.run(
        host=os.getenv('HOST', '0.0.0.0'),
        port=int(os.getenv('PORT', 5001)),  # Changed to 5001 to avoid macOS AirPlay port 5000
        debug=app.config['DEBUG']
    )

