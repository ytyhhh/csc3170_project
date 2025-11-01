import { useEffect, useState } from 'react'
import { Card, Row, Col, Statistic, Table, Tag, Button } from 'antd'
import {
  CalendarOutlined,
  CheckCircleOutlined,
  ClockCircleOutlined,
  EnvironmentOutlined,
  TeamOutlined,
  BarChartOutlined,
  EditOutlined,
} from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { reservationsAPI, adminAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import './Dashboard.css'

function Dashboard() {
  const [loading, setLoading] = useState(false)
  const [stats, setStats] = useState({
    total: 0,
    pending: 0,
    approved: 0,
    completed: 0,
  })
  const [recentReservations, setRecentReservations] = useState([])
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
        ? await adminAPI.getAllReservations()         // 管理员查看所有预约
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
      
      // 获取最近的预约
      setRecentReservations(reservations.slice(0, 5))
    } catch (error) {
      console.error('Failed to fetch data:', error)
    } finally {
      setLoading(false)
    }
  }

  const getStatusTag = (status) => {
    const statusConfig = {
      pending: { color: 'orange', text: '待审批' },
      approved: { color: 'green', text: '已批准' },
      denied: { color: 'red', text: '已拒绝' },
      completed: { color: 'blue', text: '已完成' },
      cancelled: { color: 'default', text: '已取消' },
    }
    const config = statusConfig[status] || { color: 'default', text: status }
    return <Tag color={config.color}>{config.text}</Tag>
  }

  const columns = [
    {
      title: '预约日期',
      dataIndex: 'visit_date',
      key: 'visit_date',
      render: (date) => new Date(date).toLocaleDateString('zh-CN'),
    },
    {
      title: '地点',
      dataIndex: 'location_name',
      key: 'location_name',
    },
    {
      title: '访客人数',
      dataIndex: 'visitor_count',
      key: 'visitor_count',
    },
    {
      title: '状态',
      dataIndex: 'status',
      key: 'status',
      render: (status) => getStatusTag(status),
    },
    {
      title: '操作',
      key: 'action',
      render: (_, record) => {
        const isAdmin = user?.role === 'admin' || user?.role === 'staff'
        return (
          <Button
            type="link"
            onClick={() => navigate(isAdmin ? '/dashboard/admin/reservations' : '/dashboard/reservations')}
          >
            查看详情
          </Button>
        )
      },
    },
  ]

  return (
    <div className="fade-in">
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
        <Row gutter={16}>
          {/* 访客快速操作 */}
          {user?.role === 'visitor' && (
            <>
              <Col>
                <Button
                  type="primary"
                  icon={<CalendarOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/reservations/create')}
                >
                  创建新预约
                </Button>
              </Col>
              <Col>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/locations')}
                >
                  浏览地点
                </Button>
              </Col>
              <Col>
                <Button
                  icon={<ClockCircleOutlined />}
                  size="large"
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
              <Col>
                <Button
                  type="primary"
                  icon={<TeamOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/admin/reservations')}
                >
                  预约管理
                </Button>
              </Col>
              <Col>
                <Button
                  icon={<BarChartOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/admin/reports')}
                >
                  统计报表
                </Button>
              </Col>
              <Col>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/locations')}
                >
                  浏览地点
                </Button>
              </Col>
              {stats.pending > 0 && (
                <Col>
                  <Button
                    type="primary"
                    danger
                    icon={<ClockCircleOutlined />}
                    size="large"
                    onClick={() => navigate('/dashboard/admin/reservations')}
                  >
                    待处理 ({stats.pending})
                  </Button>
                </Col>
              )}
            </>
          )}

          {/* 管理员快速操作 */}
          {user?.role === 'admin' && (
            <>
              <Col>
                <Button
                  type="primary"
                  icon={<TeamOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/admin/reservations')}
                >
                  预约管理
                </Button>
              </Col>
              <Col>
                <Button
                  icon={<BarChartOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/admin/reports')}
                >
                  统计报表
                </Button>
              </Col>
              <Col>
                <Button
                  icon={<EnvironmentOutlined />}
                  size="large"
                  onClick={() => navigate('/dashboard/locations')}
                >
                  地点管理
                </Button>
              </Col>
              {stats.pending > 0 && (
                <Col>
                  <Button
                    type="primary"
                    danger
                    icon={<ClockCircleOutlined />}
                    size="large"
                    onClick={() => navigate('/dashboard/admin/reservations')}
                  >
                    待处理 ({stats.pending})
                  </Button>
                </Col>
              )}
            </>
          )}
        </Row>
      </Card>

      {/* 最近的预约 */}
      <Card title="最近的预约" className="custom-card">
        <Table
          columns={columns}
          dataSource={recentReservations}
          rowKey="reservation_id"
          loading={loading}
          pagination={false}
        />
        {recentReservations.length > 0 && (
          <div style={{ marginTop: '16px', textAlign: 'center' }}>
            <Button 
              type="link" 
              onClick={() => {
                const isAdmin = user?.role === 'admin' || user?.role === 'staff'
                navigate(isAdmin ? '/dashboard/admin/reservations' : '/dashboard/reservations')
              }}
            >
              查看全部预约 →
            </Button>
          </div>
        )}
      </Card>
    </div>
  )
}

export default Dashboard

