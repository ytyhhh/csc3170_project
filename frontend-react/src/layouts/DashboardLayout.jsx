import { useState, useEffect } from 'react'
import { Outlet, useNavigate, useLocation } from 'react-router-dom'
import { Layout, Menu, Avatar, Dropdown, Badge, message } from 'antd'
import {
  DashboardOutlined,
  CalendarOutlined,
  PlusCircleOutlined,
  EnvironmentOutlined,
  BellOutlined,
  UserOutlined,
  LogoutOutlined,
  TeamOutlined,
  BarChartOutlined,
  UserDeleteOutlined,
  ScanOutlined,
  LineChartOutlined,
} from '@ant-design/icons'
import { useAuthStore } from '../store/authStore'
import { notificationsAPI } from '../services/api'
import './DashboardLayout.css'

const { Header, Sider, Content } = Layout

function DashboardLayout() {
  const [collapsed, setCollapsed] = useState(false)
  const [unreadCount, setUnreadCount] = useState(0)
  const navigate = useNavigate()
  const location = useLocation()
  const { user, logout } = useAuthStore()

  // 响应式侧边栏 - 小屏幕自动收起
  useEffect(() => {
    const handleResize = () => {
      if (window.innerWidth < 768) {
        setCollapsed(true)
      } else if (window.innerWidth >= 1024) {
        setCollapsed(false)
      }
    }

    // 初始化时检查一次
    handleResize()

    // 监听窗口大小变化
    window.addEventListener('resize', handleResize)
    return () => window.removeEventListener('resize', handleResize)
  }, [])

  // 获取未读通知数量
  const fetchUnreadCount = async () => {
    try {
      const response = await notificationsAPI.getNotifications()
      const data = Array.isArray(response.data) ? response.data : (response.data?.items || [])
      const unread = data.filter(n => !n.is_read).length
      setUnreadCount(unread)
    } catch (error) {
      // 静默失败，不显示错误信息
      console.error('获取未读通知数量失败:', error)
    }
  }

  useEffect(() => {
    if (user) {
      fetchUnreadCount()
      // 每30秒自动刷新一次未读数量
      const interval = setInterval(fetchUnreadCount, 30000)
      return () => clearInterval(interval)
    }
  }, [user])

  // 监听路径变化，如果从通知中心返回则刷新未读数量
  useEffect(() => {
    if (user && location.pathname !== '/dashboard/notifications') {
      fetchUnreadCount()
    }
  }, [location.pathname, user])

  const handleLogout = () => {
    logout()
    localStorage.removeItem('token')
    localStorage.removeItem('user')
    message.success('退出登录成功')
    navigate('/')
  }

  const userMenuItems = [
    {
      key: 'profile',
      icon: <UserOutlined />,
      label: '个人信息',
    },
    {
      type: 'divider',
    },
    {
      key: 'logout',
      icon: <LogoutOutlined />,
      label: '退出登录',
      onClick: handleLogout,
    },
  ]

  const visitorMenuItems = [
    {
      key: '/dashboard',
      icon: <DashboardOutlined />,
      label: '仪表板',
    },
    {
      key: '/dashboard/reservations',
      icon: <CalendarOutlined />,
      label: '我的预约',
    },
    {
      key: '/dashboard/reservations/create',
      icon: <PlusCircleOutlined />,
      label: '创建预约',
    },
    {
      key: '/dashboard/checkin',
      icon: <ScanOutlined />,
      label: '访客签到',
    },
    {
      key: '/dashboard/locations',
      icon: <EnvironmentOutlined />,
      label: '地点列表',
    },
    {
      key: '/dashboard/analytics',
      icon: <LineChartOutlined />,
      label: '数据分析',
    },
    {
      key: '/dashboard/notifications',
      icon: <BellOutlined />,
      label: '通知中心',
    },
  ]

  const adminMenuItems = [
    {
      key: '/dashboard',
      icon: <DashboardOutlined />,
      label: '仪表板',
    },
    {
      key: '/dashboard/locations',
      icon: <EnvironmentOutlined />,
      label: '地点列表',
    },
    {
      key: '/dashboard/analytics',
      icon: <LineChartOutlined />,
      label: '数据分析',
    },
    {
      key: '/dashboard/notifications',
      icon: <BellOutlined />,
      label: '通知中心',
    },
    {
      type: 'divider',
    },
    {
      key: 'admin',
      label: '管理功能',
      type: 'group',
    },
    {
      key: '/dashboard/admin/reservations',
      icon: <TeamOutlined />,
      label: '预约管理',
    },
    {
      key: '/dashboard/admin/blacklist',
      icon: <UserDeleteOutlined />,
      label: '黑名单管理',
    },
  ]

  const menuItems = user?.role === 'visitor' ? visitorMenuItems : adminMenuItems

  return (
    <Layout style={{ minHeight: '100vh', width: '100%', height: '100%' }}>
      <Sider
        collapsible
        collapsed={collapsed}
        onCollapse={setCollapsed}
        theme="light"
        width={250}
        breakpoint="lg"
        collapsedWidth={80}
      >
        <div className="logo">
          <img src="/white-logo-4.png" alt="CUHK-Shenzhen" className="logo-image" />
        </div>
        <Menu
          mode="inline"
          selectedKeys={[location.pathname]}
          items={menuItems}
          onClick={({ key }) => navigate(key)}
        />
      </Sider>
      <Layout>
        <Header className="dashboard-header">
          <div className="header-title">
            香港中文大学（深圳）访客管理系统
          </div>
          <div className="header-right">
            <Badge count={unreadCount} size="small">
              <BellOutlined
                style={{ fontSize: '20px', cursor: 'pointer' }}
                onClick={() => navigate('/dashboard/notifications')}
              />
            </Badge>
            <Dropdown menu={{ items: userMenuItems }} placement="bottomRight">
              <div className="user-info">
                <Avatar icon={<UserOutlined />} />
                <span className="username">{user?.username}</span>
              </div>
            </Dropdown>
          </div>
        </Header>
        <Content className="dashboard-content">
          <Outlet />
        </Content>
      </Layout>
    </Layout>
  )
}

export default DashboardLayout

