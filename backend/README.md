# CUHK(SZ) 访客管理系统 - 后端

基于Python Flask的RESTful API后端。

## 📋 功能特性

- ✅ 用户认证（注册、登录、JWT）
- ✅ 预约管理（CRUD）
- ✅ 审批流程
- ✅ 签到管理
- ✅ 通知系统
- ✅ 统计报表
- ✅ 权限控制（RBAC）
- ✅ 数据验证
- ✅ 错误处理
- ✅ 日志记录

## 🚀 快速开始

### 1. 安装依赖

```bash
# 创建虚拟环境
python3 -m venv venv

# 激活虚拟环境
# macOS/Linux:
source venv/bin/activate
# Windows:
venv\Scripts\activate

# 安装依赖
pip install -r requirements.txt
```

### 2. 配置环境变量

```bash
# 复制配置文件
cp .env.example .env

# 编辑.env文件，填写数据库配置
vi .env
```

### 3. 初始化数据库

```bash
# 确保MySQL数据库已创建并执行了所有SQL脚本
# 参考项目根目录的SQL脚本
```

### 4. 运行应用

```bash
# 开发模式
python app.py

# 或使用Flask命令
export FLASK_APP=app.py
export FLASK_ENV=development
flask run
```

应用将在 `http://localhost:5000` 启动

## 📁 项目结构

```
backend/
├── app.py                  # 应用入口
├── config.py               # 配置文件
├── models.py               # 数据库模型
├── requirements.txt        # Python依赖
├── .env.example           # 环境变量示例
│
├── routes/                 # 路由模块
│   ├── auth.py            # 认证路由
│   ├── users.py           # 用户管理
│   ├── reservations.py    # 预约管理
│   ├── locations.py       # 地点管理
│   ├── notifications.py   # 通知管理
│   ├── admin.py           # 管理员功能
│   └── checkin.py         # 签到管理
│
├── utils/                  # 工具模块
│   ├── response.py        # 响应格式
│   ├── auth.py            # 认证工具
│   ├── validators.py      # 数据验证
│   └── helpers.py         # 辅助函数
│
└── logs/                   # 日志目录
    └── app.log
```

## 🔌 API接口

### 认证相关

- `POST /api/v1/auth/register` - 用户注册
- `POST /api/v1/auth/login` - 用户登录
- `POST /api/v1/auth/logout` - 用户退出
- `GET /api/v1/auth/me` - 获取当前用户信息

### 用户管理

- `GET /api/v1/users/me` - 获取个人信息
- `PUT /api/v1/users/me` - 更新个人信息
- `PUT /api/v1/users/me/password` - 修改密码

### 预约管理

- `POST /api/v1/reservations` - 创建预约
- `GET /api/v1/reservations/my` - 获取我的预约
- `GET /api/v1/reservations/{id}` - 获取预约详情
- `PUT /api/v1/reservations/{id}` - 修改预约
- `DELETE /api/v1/reservations/{id}` - 取消预约

### 地点管理

- `GET /api/v1/locations` - 获取地点列表
- `GET /api/v1/locations/{id}` - 获取地点详情

### 管理员功能

- `GET /api/v1/admin/reservations/pending` - 待审批列表
- `POST /api/v1/admin/reservations/{id}/approve` - 审批通过
- `POST /api/v1/admin/reservations/{id}/deny` - 审批拒绝
- `GET /api/v1/admin/reports/visitor-stats` - 访客统计
- `GET /api/v1/admin/reports/location-usage` - 地点使用统计

完整API文档请参考：`../API设计文档.md`

## 🧪 测试

### 使用cURL测试

```bash
# 注册用户
curl -X POST http://localhost:5000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "test_user",
    "password": "test123",
    "email": "test@example.com",
    "phone": "13900000000",
    "affiliation": "家长"
  }'

# 登录
curl -X POST http://localhost:5000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "test_user",
    "password": "test123"
  }'

# 获取当前用户信息（需要token）
curl -X GET http://localhost:5000/api/v1/auth/me \
  -H "Authorization: Bearer YOUR_TOKEN"
```

### 使用Postman测试

1. 导入 `postman_collection.json`（如果有）
2. 设置环境变量 `base_url = http://localhost:5000/api/v1`
3. 依次测试各个接口

## 🔒 安全性

### 已实现的安全措施

- ✅ 密码使用bcrypt加密
- ✅ JWT Token认证
- ✅ 基于角色的权限控制
- ✅ 输入数据验证
- ✅ SQL注入防护（ORM）
- ✅ CORS配置
- ✅ 错误信息脱敏

### 生产环境建议

- 使用HTTPS
- 配置更强的SECRET_KEY
- 限制API请求频率
- 启用日志审计
- 定期备份数据库

## 📝 开发指南

### 添加新接口

1. 在 `routes/` 目录创建或编辑路由文件
2. 定义路由函数
3. 在 `app.py` 中注册蓝图

示例：

```python
from flask import Blueprint
from utils.response import success_response

example_bp = Blueprint('example', __name__)

@example_bp.route('/hello', methods=['GET'])
def hello():
    return success_response(data={'message': 'Hello World'})
```

### 添加数据验证

使用Pydantic模型：

```python
from pydantic import BaseModel, validator

class ExampleRequest(BaseModel):
    name: str
    age: int
    
    @validator('age')
    def validate_age(cls, v):
        if v < 0:
            raise ValueError('年龄不能为负数')
        return v
```

### 错误处理

```python
from utils.response import error_response

try:
    # 业务逻辑
    pass
except ValueError as e:
    return error_response(
        message=str(e),
        code=400,
        error_code='VALIDATION_ERROR'
    )
```

## 🐛 常见问题

### Q: 数据库连接失败？

检查 `.env` 文件中的数据库配置是否正确。

### Q: Token验证失败？

确保请求头包含正确的Authorization字段：
```
Authorization: Bearer YOUR_TOKEN
```

### Q: CORS错误？

在 `config.py` 中配置允许的前端域名。

## 📚 相关文档

- [API设计文档](../API设计文档.md)
- [数据库设计文档](../数据库设计文档.md)
- [快速开始指南](../快速开始指南.md)

## 📄 许可证

本项目仅用于学习和教育目的。

---

**开发状态**: ✅ 已完成认证模块  
**下一步**: 实现预约管理模块

