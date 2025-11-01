import { useEffect, useState } from 'react'
import { Card, Row, Col, Statistic, DatePicker, Select, Table, message } from 'antd'
import {
  UserOutlined,
  CalendarOutlined,
  EnvironmentOutlined,
  RiseOutlined,
} from '@ant-design/icons'
import { BarChart, Bar, LineChart, Line, PieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import { adminAPI } from '../../services/api'
import dayjs from 'dayjs'

const { RangePicker } = DatePicker
const { Option } = Select

const COLORS = ['#6b2c91', '#4a9b8e', '#ff6b6b', '#ffd93d', '#95e1d3']

function AdminReports() {
  const [loading, setLoading] = useState(false)
  const [dateRange, setDateRange] = useState([
    dayjs().subtract(30, 'days'),
    dayjs()
  ])
  const [visitorStats, setVisitorStats] = useState([])
  const [locationUsage, setLocationUsage] = useState([])
  const [summary, setSummary] = useState({
    total_reservations: 0,
    total_visitors: 0,
    approved_count: 0,
    approval_rate: 0,
  })

  useEffect(() => {
    fetchData()
  }, [dateRange])

  const fetchData = async () => {
    setLoading(true)
    try {
      const params = {
        start_date: dateRange[0].format('YYYY-MM-DD'),
        end_date: dateRange[1].format('YYYY-MM-DD'),
      }

      const [statsResponse, usageResponse] = await Promise.all([
        adminAPI.getVisitorStats(params),
        adminAPI.getLocationUsage(params),
      ])

      const stats = statsResponse.data || []
      const usage = usageResponse.data || []

      setVisitorStats(stats)
      setLocationUsage(usage)

      // 计算汇总数据（使用后端返回的真实数据，确保转换为数字）
      const totalReservations = stats.reduce((sum, item) => sum + Number(item.reservation_count || 0), 0)
      const approvedCount = stats.reduce((sum, item) => sum + Number(item.approved_count || 0), 0)
      const totalVisitors = stats.reduce((sum, item) => sum + Number(item.visitor_count || 0), 0)
      
      // 批准率 = (已批准预约数 / 总预约数) * 100
      const approvalRate = totalReservations > 0 ? ((approvedCount / totalReservations) * 100).toFixed(1) : 0

      setSummary({
        total_reservations: totalReservations,
        total_visitors: totalVisitors,
        approved_count: approvedCount,
        approval_rate: approvalRate,
      })
    } catch (error) {
      message.error('获取统计数据失败')
    } finally {
      setLoading(false)
    }
  }

  const locationColumns = [
    {
      title: '地点名称',
      dataIndex: 'location_name',
      key: 'location_name',
    },
    {
      title: '类别',
      dataIndex: 'category',
      key: 'category',
    },
    {
      title: '预约次数',
      dataIndex: 'reservation_count',
      key: 'reservation_count',
      sorter: (a, b) => a.reservation_count - b.reservation_count,
    },
    {
      title: '已批准',
      dataIndex: 'approved_count',
      key: 'approved_count',
      sorter: (a, b) => a.approved_count - b.approved_count,
    },
    {
      title: '总访客数',
      dataIndex: 'total_visitors',
      key: 'total_visitors',
      sorter: (a, b) => a.total_visitors - b.total_visitors,
    },
    {
      title: '平均访客数',
      dataIndex: 'avg_visitors',
      key: 'avg_visitors',
      render: (val) => val?.toFixed(1) || '0',
      sorter: (a, b) => (a.avg_visitors || 0) - (b.avg_visitors || 0),
    },
  ]

  return (
    <div className="slide-up">
      <Card className="custom-card" style={{ marginBottom: '24px' }}>
        <Row gutter={16} align="middle">
          <Col>
            <span style={{ marginRight: '8px' }}>时间范围：</span>
          </Col>
          <Col>
            <RangePicker
              value={dateRange}
              onChange={setDateRange}
              format="YYYY-MM-DD"
              allowClear={false}
            />
          </Col>
        </Row>
      </Card>

      {/* 统计概览 */}
      <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="总预约数"
              value={summary.total_reservations}
              prefix={<CalendarOutlined />}
              valueStyle={{ color: '#6b2c91' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="总访客数"
              value={Number(summary.total_visitors) || 0}
              prefix={<UserOutlined />}
              valueStyle={{ color: '#4a9b8e' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="已批准预约"
              value={summary.approved_count}
              prefix={<EnvironmentOutlined />}
              valueStyle={{ color: '#52c41a' }}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} lg={6}>
          <Card className="custom-card">
            <Statistic
              title="批准率"
              value={summary.approval_rate}
              suffix="%"
              prefix={<RiseOutlined />}
              valueStyle={{ color: '#1890ff' }}
            />
          </Card>
        </Col>
      </Row>

      {/* 图表 */}
      <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
        <Col xs={24} lg={12}>
          <Card title="访客趋势" className="custom-card">
            <ResponsiveContainer width="100%" height={300}>
              <LineChart data={visitorStats}>
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="visit_date" />
                <YAxis />
                <Tooltip />
                <Legend />
                <Line
                  type="monotone"
                  dataKey="visitor_count"
                  stroke="#6b2c91"
                  name="访客数"
                  strokeWidth={2}
                />
                <Line
                  type="monotone"
                  dataKey="reservation_count"
                  stroke="#4a9b8e"
                  name="预约数"
                  strokeWidth={2}
                />
              </LineChart>
            </ResponsiveContainer>
          </Card>
        </Col>

        <Col xs={24} lg={12}>
          <Card title="地点使用分布" className="custom-card">
            <ResponsiveContainer width="100%" height={300}>
              <PieChart>
                <Pie
                  data={locationUsage}
                  dataKey="reservation_count"
                  nameKey="location_name"
                  cx="50%"
                  cy="50%"
                  outerRadius={100}
                  label={(entry) => `${entry.location_name} (${entry.reservation_count})`}
                >
                  {locationUsage.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                  ))}
                </Pie>
                <Tooltip />
              </PieChart>
            </ResponsiveContainer>
          </Card>
        </Col>
      </Row>

      {/* 地点使用详情表 */}
      <Card title="地点使用详情" className="custom-card">
        <Table
          columns={locationColumns}
          dataSource={locationUsage}
          rowKey="location_name"
          loading={loading}
          pagination={{
            showSizeChanger: true,
            showTotal: (total) => `共 ${total} 个地点`,
          }}
        />
      </Card>
    </div>
  )
}

export default AdminReports

