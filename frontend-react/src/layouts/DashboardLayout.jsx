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
import LanguageSwitcher from '../components/LanguageSwitcher'
import { useTranslation } from 'react-i18next'
import './DashboardLayout.css'

const { Header, Sider, Content } = Layout

function DashboardLayout() {
  const [collapsed, setCollapsed] = useState(false)
  const [unreadCount, setUnreadCount] = useState(0)
  const navigate = useNavigate()
  const location = useLocation()
  const { user, logout } = useAuthStore()
  const { t, i18n } = useTranslation()

  // 确保非visitor用户始终使用中文
  useEffect(() => {
    if (user && user.role !== 'visitor') {
      i18n.changeLanguage('zh')
    }
  }, [user, i18n])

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

  const getRoleText = (role) => {
    const roleMap = {
      'visitor': '访客',
      'admin': '管理员',
      'staff': '员工'
    }
    return roleMap[role] || role
  }

  const userMenuItems = [
    {
      key: 'profile',
      icon: <UserOutlined />,
      label: `${user?.username} (${getRoleText(user?.role)})`,
    },
    {
      type: 'divider',
    },
    {
      key: 'logout',
      icon: <LogoutOutlined />,
      label: t('nav.logout'),
      onClick: handleLogout,
    },
  ]

  const visitorMenuItems = [
    {
      key: '/dashboard',
      icon: <DashboardOutlined />,
      label: t('nav.dashboard'),
    },
    {
      key: '/dashboard/reservations',
      icon: <CalendarOutlined />,
      label: t('nav.myReservations'),
    },
    {
      key: '/dashboard/reservations/create',
      icon: <PlusCircleOutlined />,
      label: t('nav.createReservation'),
    },
    {
      key: '/dashboard/checkin',
      icon: <ScanOutlined />,
      label: t('nav.checkin'),
    },
    {
      key: '/dashboard/locations',
      icon: <EnvironmentOutlined />,
      label: t('nav.locations'),
    },
    {
      key: '/dashboard/analytics',
      icon: <LineChartOutlined />,
      label: t('nav.analytics'),
    },
    {
      key: '/dashboard/notifications',
      icon: <BellOutlined />,
      label: t('nav.notifications'),
    },
  ]

  const adminMenuItems = [
    {
      key: '/dashboard',
      icon: <DashboardOutlined />,
      label: t('nav.dashboard'),
    },
    {
      key: '/dashboard/locations',
      icon: <EnvironmentOutlined />,
      label: t('nav.locations'),
    },
    {
      key: '/dashboard/analytics',
      icon: <LineChartOutlined />,
      label: t('nav.analytics'),
    },
    {
      key: '/dashboard/notifications',
      icon: <BellOutlined />,
      label: t('nav.notifications'),
    },
    {
      type: 'divider',
    },
    {
      key: 'admin',
      label: t('nav.adminGroup'),
      type: 'group',
    },
    {
      key: '/dashboard/admin/reservations',
      icon: <TeamOutlined />,
      label: t('nav.adminReservations'),
    },
    {
      key: '/dashboard/admin/blacklist',
      icon: <UserDeleteOutlined />,
      label: t('nav.blacklist'),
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
            <LanguageSwitcher />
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

