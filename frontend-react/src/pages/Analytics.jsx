import { useState, useEffect } from 'react'
import { Card, Row, Col, Statistic, Table, Tag, Spin, message, Tabs, Empty, DatePicker } from 'antd'
import { 
  FireOutlined, 
  EnvironmentOutlined,
  UserOutlined,
  LineChartOutlined,
  RiseOutlined,
  FallOutlined,
  CalendarOutlined,
  BarChartOutlined
} from '@ant-design/icons'
import { analyticsAPI, adminAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import { useLocation } from 'react-router-dom'
import { LineChart, Line, BarChart, Bar, PieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import dayjs from 'dayjs'
import './Analytics.css'

const { RangePicker } = DatePicker
const COLORS = ['#6b2c91', '#4a9b8e', '#ff6b6b', '#ffd93d', '#95e1d3']

function Analytics() {
  const { user } = useAuthStore()
  const location = useLocation()
  const [loading, setLoading] = useState(true)
  const [hotspots, setHotspots] = useState([])
  const [predictions, setPredictions] = useState([])
  const [recommendations, setRecommendations] = useState([])
  const [userBehavior, setUserBehavior] = useState(null)
  const [statsData, setStatsData] = useState(null)
  const [activeTab, setActiveTab] = useState(location.state?.activeTab || 'hotspots')
  
  // 统计报表相关状态
  const [dateRange, setDateRange] = useState([
    dayjs().subtract(30, 'days'),
    dayjs()
  ])
  const [visitorStats, setVisitorStats] = useState([])
  const [locationUsage, setLocationUsage] = useState([])
  const [checkinStats, setCheckinStats] = useState(null)
  const [reportLoading, setReportLoading] = useState(false)
  
  // 判断是否为访客
  const isVisitor = user?.role === 'visitor'
  // 判断是否为管理员/员工
  const isStaff = user?.role === 'admin' || user?.role === 'staff'

  useEffect(() => {
    fetchHotspots()
    
    // 访客获取推荐
    if (isVisitor) {
      fetchRecommendations()
      setLoading(false)
    }
    
    // 管理员/员工获取流量预测和统计数据
    if (isStaff) {
      fetchPredictions()
      fetchStatsData()
    }
  }, [isVisitor, isStaff])
  
  // 监听日期范围变化，重新获取统计报表数据
  useEffect(() => {
    if (isStaff && dateRange && dateRange[0] && dateRange[1]) {
      fetchReportData()
    }
  }, [dateRange, isStaff])
  
  // 监听路由状态变化，自动切换到指定标签页
  useEffect(() => {
    if (location.state?.activeTab) {
      setActiveTab(location.state.activeTab)
    }
  }, [location.state])

  const fetchHotspots = async () => {
    try {
      const response = await analyticsAPI.getHotspots({ days: 7 })
      // 后端返回 { code: 200, data: [...], message: "..." }
      const hotspotData = response.data || []
      // 添加排名并映射字段名
      const rankedHotspots = hotspotData.map((item, index) => ({
        ...item,
        ranking: index + 1,
        recent_bookings: item.reservation_count || 0, // 映射字段
        recent_visitors: item.visitor_count || 0 // 映射字段
      }))
      setHotspots(rankedHotspots)
    } catch (error) {
      console.error('获取热点失败:', error)
      message.error('获取热门地点数据失败')
    }
  }

  const fetchPredictions = async () => {
    try {
      const response = await analyticsAPI.predictTraffic({ days: 6 })
      setPredictions(response.data || [])
    } catch (error) {
      console.error('获取预测失败:', error)
      message.error('获取流量预测数据失败')
    }
  }

  const fetchRecommendations = async () => {
    try {
      const response = await analyticsAPI.getRecommendations({ limit: 5 })
      // 添加排名和推荐等级
      const recommendations = response.data || []
      const rankedRecommendations = recommendations.map((item, index) => {
        // 根据分数确定推荐等级
        let level = '推荐'
        if (item.score >= 80) {
          level = '强烈推荐'
        } else if (item.score >= 60) {
          level = '推荐'
        } else {
          level = '可选'
        }
        
        return {
          ...item,
          ranking: index + 1,
          level: level,
          building: item.location_name, // 如果没有building字段，使用location_name
        }
      })
      setRecommendations(rankedRecommendations)
    } catch (error) {
      console.error('获取推荐失败:', error)
      message.error('获取推荐数据失败')
    } finally {
      setLoading(false)
    }
  }

  const fetchUserBehavior = async () => {
    try {
      const response = await analyticsAPI.getUserBehavior()
      setUserBehavior(response.data)
    } catch (error) {
      console.error('获取用户行为失败:', error)
    }
  }

  const fetchStatsData = async () => {
    try {
      const params = {
        start_date: dayjs().subtract(30, 'days').format('YYYY-MM-DD'),
        end_date: dayjs().format('YYYY-MM-DD'),
      }
      const response = await adminAPI.getVisitorStats(params)
      const stats = response.data || []
      
      // 计算汇总数据
      const totalReservations = stats.reduce((sum, item) => sum + Number(item.reservation_count || 0), 0)
      const approvedCount = stats.reduce((sum, item) => sum + Number(item.approved_count || 0), 0)
      const totalVisitors = stats.reduce((sum, item) => sum + Number(item.visitor_count || 0), 0)
      const approvalRate = totalReservations > 0 ? ((approvedCount / totalReservations) * 100).toFixed(1) : 0
      
      setStatsData({
        total_reservations: totalReservations,
        approved_count: approvedCount,
        total_visitors: totalVisitors,
        approval_rate: approvalRate,
      })
    } catch (error) {
      console.error('获取统计数据失败:', error)
    } finally {
      setLoading(false)
    }
  }

  const fetchReportData = async () => {
    setReportLoading(true)
    try {
      const params = {
        start_date: dateRange[0].format('YYYY-MM-DD'),
        end_date: dateRange[1].format('YYYY-MM-DD'),
      }
      
      // 计算天数用于签到统计
      const days = dateRange[1].diff(dateRange[0], 'days')

      const [statsResponse, usageResponse, checkinResponse] = await Promise.all([
        adminAPI.getVisitorStats(params),
        adminAPI.getLocationUsage(params),
        analyticsAPI.getCheckinStats({ days }),
      ])

      setVisitorStats(statsResponse.data || [])
      setLocationUsage(usageResponse.data || [])
      setCheckinStats(checkinResponse.data || null)
    } catch (error) {
      message.error('获取统计报表数据失败')
      console.error('获取统计报表失败:', error)
    } finally {
      setReportLoading(false)
    }
  }

  const hotspotColumns = [
    {
      title: '排名',
      dataIndex: 'ranking',
      key: 'ranking',
      width: 80,
      render: (rank) => (
        <Tag color={rank === 1 ? 'gold' : rank === 2 ? 'silver' : rank === 3 ? '#cd7f32' : 'default'}>
          #{rank}
        </Tag>
      ),
    },
    {
      title: '地点名称',
      dataIndex: 'location_name',
      key: 'location_name',
      render: (text, record) => (
        <div>
          <div>{text}</div>
          <div style={{ fontSize: 12, color: '#999' }}>{record.building}</div>
        </div>
      ),
    },
    {
      title: '热度',
      dataIndex: 'hotness_level',
      key: 'hotness_level',
      render: (level) => <Tag color="red">{level}</Tag>,
    },
    {
      title: '最近预约',
      dataIndex: 'recent_bookings',
      key: 'recent_bookings',
      render: (count) => <Statistic value={count} suffix="次" valueStyle={{ fontSize: 16 }} />,
    },
    {
      title: '访客数',
      dataIndex: 'recent_visitors',
      key: 'recent_visitors',
      render: (count) => <Statistic value={count} suffix="人" valueStyle={{ fontSize: 16 }} />,
    },
    {
      title: '市场占有率',
      dataIndex: 'market_share',
      key: 'market_share',
      render: (share) => `${share}%`,
    },
  ]

  const recommendationColumns = [
    {
      title: '排名',
      dataIndex: 'ranking',
      key: 'ranking',
      width: 80,
      render: (rank) => (
        <Tag color={rank === 1 ? 'gold' : rank === 2 ? 'silver' : rank === 3 ? '#cd7f32' : 'default'}>
          #{rank}
        </Tag>
      ),
    },
    {
      title: '推荐度',
      dataIndex: 'level',
      key: 'level',
      render: (level) => (
        <Tag color={level === '强烈推荐' ? 'red' : level === '推荐' ? 'orange' : 'default'}>
          {level}
        </Tag>
      ),
    },
    {
      title: '地点名称',
      dataIndex: 'location_name',
      key: 'location_name',
    },
    {
      title: '推荐原因',
      dataIndex: 'reason',
      key: 'reason',
    },
    {
      title: '评分',
      dataIndex: 'score',
      key: 'score',
      render: (score) => (
        <Statistic 
          value={score} 
          precision={1} 
          valueStyle={{ fontSize: 16, color: '#1890ff' }} 
        />
      ),
    },
  ]

  // 将预测数据转换为图表格式
  const chartData = predictions.slice(0, 6).map(p => {
    const date = p.date || ''
    const dateObj = dayjs(date)
    const weekdays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六']
    return {
      date: date.substring(5), // 只显示月-日
      weekday: weekdays[dateObj.day()],
      visitors: p.predicted_count || 0,
      confidence: (p.confidence * 100).toFixed(1) + '%'
    }
  })

  if (loading) {
    return (
      <div style={{ textAlign: 'center', padding: '100px 0' }}>
        <Spin size="large" tip="加载中..." />
      </div>
    )
  }

  return (
    <div className="slide-up page-container">
      <Row gutter={[16, 16]} style={{ marginBottom: 24 }}>
        {/* 访客显示：热门地点 + 推荐地点 */}
        {isVisitor && (
          <>
            <Col span={12}>
              <Card>
                <Statistic
                  title="热门地点"
                  value={hotspots.length}
                  prefix={<FireOutlined />}
                  suffix="个"
                  valueStyle={{ color: '#cf1322' }}
                />
              </Card>
            </Col>
            <Col span={12}>
              <Card>
                <Statistic
                  title="推荐地点"
                  value={recommendations.length}
                  prefix={<EnvironmentOutlined />}
                  suffix="个"
                  valueStyle={{ color: '#3f8600' }}
                />
              </Card>
            </Col>
          </>
        )}
        
        {/* 管理员/员工显示：热门地点 + 统计数据 */}
        {isStaff && (
          <>
            <Col span={6}>
              <Card>
                <Statistic
                  title="活跃热门地点"
                  value={hotspots.length}
                  prefix={<FireOutlined />}
                  suffix="个"
                  valueStyle={{ color: '#cf1322' }}
                />
              </Card>
            </Col>
            <Col span={6}>
              <Card>
                <Statistic
                  title="近30天总预约"
                  value={statsData?.total_reservations || 0}
                  prefix={<CalendarOutlined />}
                  suffix="次"
                  valueStyle={{ color: '#1890ff' }}
                />
              </Card>
            </Col>
            <Col span={6}>
              <Card>
                <Statistic
                  title="近30天访客"
                  value={statsData?.total_visitors || 0}
                  prefix={<UserOutlined />}
                  suffix="人"
                  valueStyle={{ color: '#3f8600' }}
                />
              </Card>
            </Col>
            <Col span={6}>
              <Card>
                <Statistic
                  title="预约批准率"
                  value={statsData?.approval_rate || 0}
                  prefix={<RiseOutlined />}
                  suffix="%"
                  valueStyle={{ color: '#faad14' }}
                />
              </Card>
            </Col>
          </>
        )}
      </Row>

      <Tabs activeKey={activeTab} onChange={setActiveTab}>
        <Tabs.TabPane tab={<span><FireOutlined />热门排行</span>} key="hotspots">
          <Card title="🔥 最近7天热门地点排行榜" className="custom-card">
            <div className="hotspot-table-wrapper">
              {hotspots.length > 0 ? (
                <Table
                  columns={hotspotColumns}
                  dataSource={hotspots}
                  rowKey="location_id"
                  pagination={false}
                  scroll={{ x: 'max-content' }}
                />
              ) : (
                <Empty description="暂无热门地点数据" />
              )}
            </div>
          </Card>
        </Tabs.TabPane>

        {isStaff && (
          <Tabs.TabPane tab={<span><LineChartOutlined />流量预测</span>} key="predictions">
          <Card title="📈 未来3个周末访客流量预测" className="custom-card">
            {chartData.length > 0 ? (
              <div className="prediction-chart-container">
                <ResponsiveContainer width="100%" height={400}>
                  <LineChart data={chartData}>
                    <CartesianGrid strokeDasharray="3 3" />
                    <XAxis dataKey="date" />
                    <YAxis />
                    <Tooltip 
                      content={({ payload }) => {
                        if (payload && payload.length) {
                          const data = payload[0].payload
                          return (
                            <div style={{ 
                              background: 'white', 
                              padding: '10px', 
                              border: '1px solid #ddd',
                              borderRadius: '4px'
                            }}>
                              <p><strong>{data.date} ({data.weekday})</strong></p>
                              <p>预测访客: {data.visitors}人</p>
                              <p>趋势: <Tag color={
                                data.trend === '上升趋势' ? 'green' : 
                                data.trend === '下降趋势' ? 'red' : 'blue'
                              }>{data.trend}</Tag></p>
                            </div>
                          )
                        }
                        return null
                      }}
                    />
                    <Legend />
                    <Line 
                      type="monotone" 
                      dataKey="visitors" 
                      stroke="#1890ff" 
                      strokeWidth={2}
                      name="预测访客数"
                      dot={{ r: 6 }}
                    />
                  </LineChart>
                </ResponsiveContainer>
                <div style={{ marginTop: 16, textAlign: 'center', color: '#666' }}>
                  💡 预测基于过去90天的历史数据和趋势分析
                </div>
              </div>
            ) : (
              <Empty description="暂无预测数据" />
            )}
          </Card>
        </Tabs.TabPane>
        )}

        {isStaff && (
          <Tabs.TabPane tab={<span><BarChartOutlined />统计报表</span>} key="reports">
            <div className="stats-report-container">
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

              {/* 图表 */}
              <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
              <Col xs={24} lg={12}>
                <Card title="访客趋势" className="custom-card" loading={reportLoading}>
                  {visitorStats.length > 0 ? (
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
                  ) : (
                    <Empty description="暂无数据" style={{ padding: '60px 0' }} />
                  )}
                </Card>
              </Col>

              <Col xs={24} lg={12}>
                <Card title="地点使用分布" className="custom-card" loading={reportLoading}>
                  {locationUsage.length > 0 ? (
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
                  ) : (
                    <Empty description="暂无数据" style={{ padding: '60px 0' }} />
                  )}
                </Card>
              </Col>
            </Row>

            {/* 访客签到统计 */}
            {checkinStats && (
              <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
                <Col span={24}>
                  <Card 
                    title="📝 访客签到情况统计" 
                    className="custom-card" 
                    loading={reportLoading}
                  >
                    {/* 汇总数据 */}
                    <Row gutter={16} style={{ marginBottom: '24px' }}>
                      <Col xs={24} sm={8}>
                        <Statistic
                          title="总签到次数"
                          value={checkinStats.total_checkins}
                          prefix={<UserOutlined />}
                        />
                      </Col>
                      <Col xs={24} sm={8}>
                        <Statistic
                          title="签到访客人数"
                          value={checkinStats.total_unique_visitors}
                          prefix={<UserOutlined />}
                        />
                      </Col>
                      <Col xs={24} sm={8}>
                        <Statistic
                          title="签到地点数"
                          value={checkinStats.total_unique_locations}
                          prefix={<EnvironmentOutlined />}
                        />
                      </Col>
                    </Row>

                    {/* 每日签到趋势 */}
                    {checkinStats.daily_stats && checkinStats.daily_stats.length > 0 && (
                      <div style={{ marginBottom: '24px' }}>
                        <h4 style={{ marginBottom: '16px' }}>每日签到趋势</h4>
                        <ResponsiveContainer width="100%" height={250}>
                          <BarChart data={checkinStats.daily_stats}>
                            <CartesianGrid strokeDasharray="3 3" />
                            <XAxis dataKey="date" />
                            <YAxis />
                            <Tooltip />
                            <Legend />
                            <Bar 
                              dataKey="checkin_count" 
                              fill="#6b2c91" 
                              name="签到次数" 
                            />
                            <Bar 
                              dataKey="total_visitor_count" 
                              fill="#4a9b8e" 
                              name="访客总人数" 
                            />
                          </BarChart>
                        </ResponsiveContainer>
                      </div>
                    )}

                    {/* 地点签到排行 */}
                    {checkinStats.location_stats && checkinStats.location_stats.length > 0 && (
                      <div>
                        <h4 style={{ marginBottom: '16px' }}>地点签到排行榜</h4>
                        <div className="checkin-stats-table-container">
                          <Table
                            dataSource={checkinStats.location_stats.map((item, index) => ({
                              ...item,
                              key: index,
                              rank: index + 1,
                            }))}
                            pagination={false}
                            size="small"
                            columns={[
                              {
                                title: '排名',
                                dataIndex: 'rank',
                                key: 'rank',
                                width: 80,
                                render: (rank) => (
                                  <Tag color={rank === 1 ? 'gold' : rank === 2 ? 'silver' : rank === 3 ? '#cd7f32' : 'default'}>
                                    #{rank}
                                  </Tag>
                                ),
                              },
                              {
                                title: '地点名称',
                                dataIndex: 'location_name',
                                key: 'location_name',
                              },
                              {
                                title: '签到次数',
                                dataIndex: 'checkin_count',
                                key: 'checkin_count',
                                render: (count) => <Tag color="blue">{count}</Tag>,
                              },
                              {
                                title: '访客总人数',
                                dataIndex: 'total_visitors',
                                key: 'total_visitors',
                                render: (count) => <Tag color="green">{count}</Tag>,
                              },
                            ]}
                          />
                        </div>
                      </div>
                    )}
                  </Card>
                </Col>
              </Row>
            )}
            </div>
          </Tabs.TabPane>
        )}

        {isVisitor && (
          <Tabs.TabPane tab={<span><RiseOutlined />个性推荐</span>} key="recommendations">
          <Card title="⭐ 为您推荐的热门地点" className="custom-card">
            {recommendations.length > 0 ? (
              <Table
                columns={recommendationColumns}
                dataSource={recommendations}
                rowKey="location_id"
                pagination={false}
                scroll={{ x: 'max-content' }}
              />
            ) : (
              <Empty description="暂无推荐数据" />
            )}
          </Card>
        </Tabs.TabPane>
        )}
      </Tabs>
    </div>
  )
}

export default Analytics

