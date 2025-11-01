# 项目结构说明

```
csc3170-visitor-management/
│
├── README.md                    # 项目主文档
├── LICENSE                      # MIT开源协议
├── CONTRIBUTING.md              # 贡献指南
├── STRUCTURE.md                 # 本文件
├── .gitignore                   # Git忽略文件配置
│
├── database/                    # 数据库脚本
│   ├── README.md               # 数据库文档
│   ├── 00_setup_all.sql       # 一键安装脚本
│   ├── 01_create_tables.sql   # 建表脚本
│   ├── 02_triggers.sql        # 触发器
│   ├── 03_stored_procedures.sql # 存储过程
│   ├── 04_views_and_indexes.sql # 视图和索引
│   ├── 05_sample_data.sql     # 测试数据
│   └── 06_complex_queries.sql # 复杂查询示例
│
├── backend/                     # Flask后端
│   ├── README.md               # 后端文档
│   ├── app.py                  # 应用入口
│   ├── config.py               # 配置文件
│   ├── models.py               # 数据模型
│   ├── requirements.txt        # Python依赖
│   ├── run.sh                  # 启动脚本
│   ├── venv/                   # 虚拟环境（已忽略）
│   ├── routes/                 # 路由模块
│   │   ├── __init__.py
│   │   ├── auth.py            # 认证路由
│   │   ├── reservations.py   # 预约路由
│   │   ├── locations.py      # 地点路由
│   │   ├── admin.py           # 管理员路由
│   │   └── checkin.py         # 签到路由
│   └── utils/                  # 工具模块
│       ├── __init__.py
│       ├── auth.py            # 认证工具
│       └── response.py        # 响应格式化
│
└── frontend-react/              # React前端
    ├── README.md               # 前端文档
    ├── package.json            # NPM依赖
    ├── vite.config.js          # Vite配置
    ├── index.html              # HTML入口
    ├── node_modules/           # NPM包（已忽略）
    ├── public/                 # 静态资源
    │   └── white-logo-4.png   # LOGO
    └── src/                    # 源代码
        ├── main.jsx           # 应用入口
        ├── App.jsx            # 根组件
        ├── App.css            # 全局样式
        ├── index.css          # 基础样式
        ├── services/          # API服务
        │   └── api.js         # API封装
        ├── store/             # 状态管理
        │   └── authStore.js   # 认证状态
        ├── layouts/           # 布局组件
        │   ├── DashboardLayout.jsx
        │   └── DashboardLayout.css
        └── pages/             # 页面组件
            ├── Login.jsx              # 登录页
            ├── Register.jsx           # 注册页
            ├── Dashboard.jsx          # 仪表板
            ├── Locations.jsx          # 地点列表
            ├── CreateReservation.jsx  # 创建预约
            ├── MyReservations.jsx     # 我的预约
            ├── Notifications.jsx      # 通知中心
            └── admin/                 # 管理员页面
                ├── AdminReservations.jsx  # 预约管理
                └── AdminReports.jsx       # 统计报表
```

## 📂 目录说明

### 根目录
- 包含项目文档和配置文件
- LICENSE采用MIT协议

### database/
- 所有SQL脚本按顺序编号
- 建议按01-06顺序执行
- 包含完整的测试数据

### backend/
- Flask + SQLAlchemy架构
- 模块化路由设计
- JWT认证机制
- RESTful API设计

### frontend-react/
- Vite + React 18
- Ant Design UI组件
- Zustand状态管理
- Recharts数据可视化

## 🔧 关键文件

| 文件 | 说明 |
|------|------|
| `backend/app.py` | Flask应用入口 |
| `backend/models.py` | 数据库模型定义 |
| `backend/routes/admin.py` | 管理员API |
| `frontend-react/src/main.jsx` | React应用入口 |
| `frontend-react/src/services/api.js` | API封装 |
| `database/00_setup_all.sql` | 数据库一键安装 |

## 📊 代码统计

- **总行数**: ~15,000+ 行
- **Python**: ~3,000 行
- **JavaScript/JSX**: ~5,000 行
- **SQL**: ~3,000 行
- **组件数**: 15+ 个
- **API接口**: 20+ 个

---

**最后更新**: 2025-11-01
