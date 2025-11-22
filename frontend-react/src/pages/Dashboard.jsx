import { useEffect, useState } from 'react'
import { Card, Row, Col, Statistic, Button } from 'antd'
import {
  CalendarOutlined,
  CheckCircleOutlined,
  ClockCircleOutlined,
  EnvironmentOutlined,
  TeamOutlined,
  BarChartOutlined,
} from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { reservationsAPI, adminAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import { useTranslation } from 'react-i18next'
import { LineChart, Line, PieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import dayjs from 'dayjs'
import './Dashboard.css'

const COLORS = ['#6b2c91', '#4a9b8e', '#ff6b6b', '#ffd93d', '#95e1d3']

function Dashboard() {
  const [loading, setLoading] = useState(false)
  const [stats, setStats] = useState({
    total: 0,
    pending: 0,
    approved: 0,
    completed: 0,
  })
  const [visitorTrendData, setVisitorTrendData] = useState([])
  const [locationDistributionData, setLocationDistributionData] = useState([])
  const navigate = useNavigate()
  const { user } = useAuthStore()
  const { t, i18n } = useTranslation()
  
  // 判断是否为管理员或员工
  const isStaffOrAdmin = user?.role === 'admin' || user?.role === 'staff'

  useEffect(() => {
    fetchData()
  }, [i18n.language])

  const fetchData = async () => {
    setLoading(true)
    try {
      // 管理员和工作人员查看所有预约，普通用户查看自己的预约
      const isAdmin = user?.role === 'admin' || user?.role === 'staff'
      const response = isAdmin 
        ? await adminAPI.getAllReservations({ limit: 1000 })  // 管理员查看所有预约，设置大limit避免分页限制
        : await reservationsAPI.getMyReservations()   // 普通用户查看自己的预约
      
      // API响应格式：{ code: 200, data: { items: [...] } } 或 { code: 200, data: [...] }
      const reservations = response?.data?.items || response?.data || []
      
      // 计算统计数据（只统计有效预约：pending, approved, completed）
      const validReservations = reservations.filter(r => 
        r.status === 'pending' || r.status === 'approved' || r.status === 'completed'
      )
      const stats = {
        total: validReservations.length,  // 只统计有效预约，不包含denied和cancelled
        pending: reservations.filter(r => r.status === 'pending').length,
        approved: reservations.filter(r => r.status === 'approved').length,
        completed: reservations.filter(r => r.status === 'completed').length,
      }
      setStats(stats)
      
      // 只为管理员和员工生成图表数据
      if (isStaffOrAdmin) {
        // 生成访客趋势数据 (最近的周末，最多显示6个周末日期)
        const weekendDates = []
        let daysBack = 0
        while (weekendDates.length < 6 && daysBack < 90) {
          const date = dayjs().subtract(daysBack, 'days')
          const dayOfWeek = date.day() // 0=周日, 6=周六
          if (dayOfWeek === 0 || dayOfWeek === 6) {
            weekendDates.push(date)
          }
          daysBack++
        }
        
        // 反转数组，使最早的日期在前面
        weekendDates.reverse()
        
        const weekendTrendData = weekendDates.map(date => {
          const dateStr = date.format('YYYY-MM-DD')
          const dayReservations = reservations.filter(r => 
            dayjs(r.visit_date).format('YYYY-MM-DD') === dateStr
          )
          return {
            date: date.format('MM-DD'),
            [t('dashboard.chart.visitors')]: dayReservations.reduce((sum, r) => sum + (r.visitor_count || 0), 0),
            [t('dashboard.chart.reservations')]: dayReservations.length
          }
        })
        setVisitorTrendData(weekendTrendData)
        
        // 生成地点分布数据
        const locationStats = {}
        const isEnglish = i18n.language === 'en'
        reservations.forEach(r => {
          // 根据当前语言选择地点名称
          const locationName = isEnglish && r.location_name_en ? r.location_name_en : r.location_name
          if (locationName) {
            locationStats[locationName] = (locationStats[locationName] || 0) + 1
          }
        })
        const locationData = Object.entries(locationStats)
          .map(([name, value]) => ({ name, value }))
          .sort((a, b) => b.value - a.value)
          .slice(0, 5) // 只显示前5个地点
        setLocationDistributionData(locationData)
      }
      
    } catch (error) {
      console.error('Failed to fetch data:', error)
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="fade-in page-container">
      <h1 style={{ marginBottom: '24px' }}>
        {t('common.welcome')}, {user?.username}！
      </h1>

      {/* 统计卡片 */}
      <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title={t('dashboard.stats.totalReservations')}
              value={stats.total}
              prefix={<CalendarOutlined />}
              valueStyle={{ color: '#6b2c91' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title={t('dashboard.stats.pendingApproval')}
              value={stats.pending}
              prefix={<ClockCircleOutlined />}
              valueStyle={{ color: '#faad14' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title={t('dashboard.stats.approvedReservations')}
              value={stats.approved}
              prefix={<CheckCircleOutlined />}
              valueStyle={{ color: '#52c41a' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title={t('dashboard.stats.completedReservations')}
              value={stats.completed}
              prefix={<EnvironmentOutlined />}
              valueStyle={{ color: '#1890ff' }}
            />
          </Card>
        </Col>
      </Row>

      {/* 快速操作 */}
      <Card
        title={t('dashboard.quickActions')}
        className="custom-card"
        style={{ marginBottom: '24px' }}
      >
        <Row gutter={[16, 16]}>
          {/* 访客快速操作 */}
          {user?.role === 'visitor' && (
            <>
              <Col xs={24} sm={12} md={8}>
                <Button
                  type="primary"
                  icon={<CalendarOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/reservations/create')}
                >
                  {t('dashboard.createReservation')}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/locations')}
                >
                  {t('dashboard.viewLocations')}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<ClockCircleOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/reservations')}
                >
                  {t('dashboard.myReservations')}
                </Button>
              </Col>
            </>
          )}

          {/* 员工快速操作 */}
          {user?.role === 'staff' && (
            <>
              <Col xs={24} sm={12} md={8}>
                <Button
                  type={stats.pending > 0 ? "primary" : "default"}
                  danger={stats.pending > 0}
                  icon={stats.pending > 0 ? <ClockCircleOutlined /> : <TeamOutlined />}
                  size="large"
                  block
                  onClick={() => navigate(
                    stats.pending > 0 
                      ? '/dashboard/admin/reservations?status=pending'  // 有待处理时跳转到待审批筛选
                      : '/dashboard/admin/reservations'                  // 没有待处理时显示所有
                  )}
                >
                  {stats.pending > 0 ? `${t('dashboard.stats.pendingApproval')} (${stats.pending})` : t('nav.adminReservations')}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<BarChartOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/analytics', { state: { activeTab: 'reports' } })}
                >
                  {t('dashboard.reports')}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/locations')}
                >
                  {t('dashboard.viewLocations')}
                </Button>
              </Col>
            </>
          )}

          {/* 管理员快速操作 */}
          {user?.role === 'admin' && (
            <>
              <Col xs={24} sm={12} md={8}>
                <Button
                  type={stats.pending > 0 ? "primary" : "default"}
                  danger={stats.pending > 0}
                  icon={stats.pending > 0 ? <ClockCircleOutlined /> : <TeamOutlined />}
                  size="large"
                  block
                  onClick={() => navigate(
                    stats.pending > 0 
                      ? '/dashboard/admin/reservations?status=pending'  // 有待处理时跳转到待审批筛选
                      : '/dashboard/admin/reservations'                  // 没有待处理时显示所有
                  )}
                >
                  {stats.pending > 0 ? `${t('dashboard.stats.pendingApproval')} (${stats.pending})` : t('nav.adminReservations')}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<BarChartOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/analytics', { state: { activeTab: 'reports' } })}
                >
                  {t('dashboard.reports')}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/locations')}
                >
                  {t('dashboard.viewLocations')}
                </Button>
              </Col>
            </>
          )}
        </Row>
      </Card>

      {/* 数据可视化 - 仅对管理员和员工显示 */}
      {isStaffOrAdmin && (
        <Row gutter={[16, 16]} style={{ marginTop: '24px' }}>
          <Col xs={24} lg={12}>
            <Card title={t('dashboard.visitorTrend')} className="custom-card">
              {visitorTrendData.length > 0 ? (
                <ResponsiveContainer width="100%" height={300}>
                  <LineChart data={visitorTrendData}>
                    <CartesianGrid strokeDasharray="3 3" />
                    <XAxis dataKey="date" />
                    <YAxis />
                    <Tooltip />
                    <Legend />
                    <Line type="monotone" dataKey={t('dashboard.chart.visitors')} stroke="#6b2c91" strokeWidth={2} />
                    <Line type="monotone" dataKey={t('dashboard.chart.reservations')} stroke="#4a9b8e" strokeWidth={2} />
                  </LineChart>
                </ResponsiveContainer>
              ) : (
                <div style={{ textAlign: 'center', padding: '60px 0', color: '#999' }}>
                  {t('dashboard.noRecentReservations')}
                </div>
              )}
            </Card>
          </Col>
          <Col xs={24} lg={12}>
            <Card title={t('dashboard.locationDistribution')} className="custom-card">
              {locationDistributionData.length > 0 ? (
                <ResponsiveContainer width="100%" height={300}>
                  <PieChart>
                    <Pie
                      data={locationDistributionData}
                      cx="50%"
                      cy="50%"
                      labelLine={true}
                      label={(entry) => {
                        const firstName = entry.name.split(' ')[0]
                        return `${firstName} (${entry.value})`
                      }}
                      outerRadius={100}
                      fill="#8884d8"
                      dataKey="value"
                    >
                      {locationDistributionData.map((entry, index) => (
                        <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                      ))}
                    </Pie>
                    <Tooltip />
                  </PieChart>
                </ResponsiveContainer>
              ) : (
                <div style={{ textAlign: 'center', padding: '60px 0', color: '#999' }}>
                  {t('dashboard.noRecentReservations')}
                </div>
              )}
            </Card>
          </Col>
        </Row>
      )}
    </div>
  )
}

export default Dashboard

