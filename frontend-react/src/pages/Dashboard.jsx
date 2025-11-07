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

  useEffect(() => {
    fetchData()
  }, [])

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
      
      // 计算统计数据
      const stats = {
        total: reservations.length,
        pending: reservations.filter(r => r.status === 'pending').length,
        approved: reservations.filter(r => r.status === 'approved').length,
        completed: reservations.filter(r => r.status === 'completed').length,
      }
      setStats(stats)
      
      // 生成访客趋势数据 (最近7天)
      const last7Days = Array.from({ length: 7 }, (_, i) => {
        const date = dayjs().subtract(6 - i, 'days')
        const dateStr = date.format('YYYY-MM-DD')
        const dayReservations = reservations.filter(r => 
          dayjs(r.visit_date).format('YYYY-MM-DD') === dateStr
        )
        return {
          date: date.format('MM-DD'),
          访客数: dayReservations.reduce((sum, r) => sum + (r.visitor_count || 0), 0),
          预约数: dayReservations.length
        }
      })
      setVisitorTrendData(last7Days)
      
      // 生成地点分布数据
      const locationStats = {}
      reservations.forEach(r => {
        if (r.location_name) {
          locationStats[r.location_name] = (locationStats[r.location_name] || 0) + 1
        }
      })
      const locationData = Object.entries(locationStats)
        .map(([name, value]) => ({ name, value }))
        .sort((a, b) => b.value - a.value)
        .slice(0, 5) // 只显示前5个地点
      setLocationDistributionData(locationData)
      
    } catch (error) {
      console.error('Failed to fetch data:', error)
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="fade-in page-container">
      <h1 style={{ marginBottom: '24px' }}>
        欢迎回来，{user?.username}！
      </h1>

      {/* 统计卡片 */}
      <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="总预约数"
              value={stats.total}
              prefix={<CalendarOutlined />}
              valueStyle={{ color: '#6b2c91' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="待审批"
              value={stats.pending}
              prefix={<ClockCircleOutlined />}
              valueStyle={{ color: '#faad14' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="已批准"
              value={stats.approved}
              prefix={<CheckCircleOutlined />}
              valueStyle={{ color: '#52c41a' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="已完成"
              value={stats.completed}
              prefix={<EnvironmentOutlined />}
              valueStyle={{ color: '#1890ff' }}
            />
          </Card>
        </Col>
      </Row>

      {/* 快速操作 */}
      <Card
        title="快速操作"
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
                  创建新预约
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/locations')}
                >
                  浏览地点
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<ClockCircleOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/reservations')}
                >
                  我的预约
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
                  {stats.pending > 0 ? `待处理 (${stats.pending})` : '预约管理'}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<BarChartOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/analytics', { state: { activeTab: 'reports' } })}
                >
                  统计报表
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/locations')}
                >
                  浏览地点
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
                  {stats.pending > 0 ? `待处理 (${stats.pending})` : '预约管理'}
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<BarChartOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/analytics', { state: { activeTab: 'reports' } })}
                >
                  统计报表
                </Button>
              </Col>
              <Col xs={24} sm={12} md={8}>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  block
                  onClick={() => navigate('/dashboard/locations')}
                >
                  地点管理
                </Button>
              </Col>
            </>
          )}
        </Row>
      </Card>

      {/* 数据可视化 */}
      <Row gutter={[16, 16]}>
        <Col xs={24} lg={12}>
          <Card title="访客趋势" className="custom-card">
            {visitorTrendData.length > 0 ? (
              <ResponsiveContainer width="100%" height={300}>
                <LineChart data={visitorTrendData}>
                  <CartesianGrid strokeDasharray="3 3" />
                  <XAxis dataKey="date" />
                  <YAxis />
                  <Tooltip />
                  <Legend />
                  <Line type="monotone" dataKey="访客数" stroke="#6b2c91" strokeWidth={2} />
                  <Line type="monotone" dataKey="预约数" stroke="#4a9b8e" strokeWidth={2} />
                </LineChart>
              </ResponsiveContainer>
            ) : (
              <div style={{ textAlign: 'center', padding: '60px 0', color: '#999' }}>
                暂无数据
              </div>
            )}
          </Card>
        </Col>
        <Col xs={24} lg={12}>
          <Card title="地点使用分布" className="custom-card">
            {locationDistributionData.length > 0 ? (
              <ResponsiveContainer width="100%" height={300}>
                <PieChart>
                  <Pie
                    data={locationDistributionData}
                    cx="50%"
                    cy="50%"
                    labelLine={true}
                    label={(entry) => `${entry.name} (${entry.value})`}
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
                暂无数据
              </div>
            )}
          </Card>
        </Col>
      </Row>
    </div>
  )
}

export default Dashboard

