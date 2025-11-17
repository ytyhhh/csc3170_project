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
  BarChartOutlined,
  ClockCircleOutlined
} from '@ant-design/icons'
import { analyticsAPI, adminAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import { useLocation } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import { LineChart, Line, BarChart, Bar, PieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import dayjs from 'dayjs'
import './Analytics.css'

const { RangePicker } = DatePicker
const COLORS = ['#6b2c91', '#4a9b8e', '#ff6b6b', '#ffd93d', '#95e1d3']

function Analytics() {
  const { user } = useAuthStore()
  const location = useLocation()
  const { t, i18n } = useTranslation()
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
      message.error(t('analytics.fetchHotspotsFailed'))
    }
  }

  const fetchPredictions = async () => {
    try {
      const response = await analyticsAPI.predictTraffic({ days: 6 })
      setPredictions(response.data || [])
    } catch (error) {
      console.error('获取预测失败:', error)
      message.error(t('analytics.fetchPredictionsFailed'))
    }
  }

  const fetchRecommendations = async () => {
    try {
      const response = await analyticsAPI.getRecommendations({ limit: 5 })
      // 添加排名和推荐等级
      const recommendations = response.data || []
      const rankedRecommendations = recommendations.map((item, index) => {
        return {
          ...item,
          ranking: index + 1,
          building: item.location_name, // 如果没有building字段，使用location_name
        }
      })
      setRecommendations(rankedRecommendations)
    } catch (error) {
      console.error('获取推荐失败:', error)
      message.error(t('analytics.fetchRecommendationsFailed'))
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
      message.error(t('analytics.fetchReportsFailed'))
      console.error('获取统计报表失败:', error)
    } finally {
      setReportLoading(false)
    }
  }

  // 翻译趋势文本
  const translateTrend = (trendText) => {
    if (trendText === '上升趋势') return t('analytics.predictions.trendUp')
    if (trendText === '下降趋势') return t('analytics.predictions.trendDown')
    if (trendText === '平稳趋势') return t('analytics.predictions.trendStable')
    return trendText
  }

  // 翻译热度级别为火焰emoji
  const translateHotness = (hotnessLevel) => {
    if (!hotnessLevel) return '🔥'
    
    // 使用includes来支持不同格式的后端返回值
    if (hotnessLevel.includes('超级热门')) return '🔥🔥🔥🔥🔥🔥'
    if (hotnessLevel.includes('很热门')) return '🔥🔥🔥🔥🔥'
    if (hotnessLevel.includes('热门')) return '🔥🔥🔥🔥'
    if (hotnessLevel.includes('一般') || hotnessLevel.includes('普通')) return '🔥🔥🔥'
    if (hotnessLevel.includes('较冷门') || hotnessLevel.includes('冷门')) return '🔥🔥'
    
    return '🔥'
  }

  const hotspotColumns = [
    {
      title: t('analytics.hotspots.rank'),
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
      title: t('analytics.hotspots.locationName'),
      dataIndex: 'location_name',
      key: 'location_name',
      render: (text, record) => (
        <div>
          <div>{i18n.language === 'en' && record.location_name_en ? record.location_name_en : text}</div>
          <div style={{ fontSize: 12, color: '#999' }}>
            {i18n.language === 'en' && record.building_en ? record.building_en : record.building}
          </div>
        </div>
      ),
    },
    {
      title: t('analytics.hotspots.trend'),
      dataIndex: 'hotness_level',
      key: 'hotness_level',
      render: (level) => (
        <span style={{ fontSize: '16px' }}>{translateHotness(level)}</span>
      ),
    },
    {
      title: t('analytics.hotspots.recentBookings'),
      dataIndex: 'recent_bookings',
      key: 'recent_bookings',
      render: (count) => <Statistic value={count} valueStyle={{ fontSize: 16 }} />,
    },
    {
      title: t('analytics.hotspots.visitors'),
      dataIndex: 'recent_visitors',
      key: 'recent_visitors',
      render: (count) => <Statistic value={count} valueStyle={{ fontSize: 16 }} />,
    },
    {
      title: t('analytics.hotspots.marketShare'),
      dataIndex: 'market_share',
      key: 'market_share',
      render: (share) => `${share}%`,
    },
  ]

  const recommendationColumns = [
    {
      title: t('analytics.recommendations.rank'),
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
      title: t('analytics.recommendations.level'),
      dataIndex: 'level',
      key: 'level',
      render: (level) => {
        // 根据后端返回的中文值翻译
        let translatedLevel = level;
        let color = 'default';
        
        if (level === '强烈推荐') {
          translatedLevel = t('analytics.recommendations.highlyRecommended');
          color = 'red';
        } else if (level === '推荐') {
          translatedLevel = t('analytics.recommendations.recommended');
          color = 'orange';
        } else if (level === '可选') {
          translatedLevel = t('analytics.recommendations.normal');
          color = 'default';
        }
        
        return <Tag color={color}>{translatedLevel}</Tag>;
      },
    },
    {
      title: t('analytics.recommendations.locationName'),
      dataIndex: 'location_name',
      key: 'location_name',
      render: (text, record) => (
        i18n.language === 'en' && record.location_name_en ? record.location_name_en : text
      )
    },
  ]

  // 将预测数据转换为图表格式
  const chartData = predictions.slice(0, 6).map(p => {
    const date = p.date || ''
    const dateObj = dayjs(date)
    const dayIndex = dateObj.day()
    const weekdayKeys = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat']
    return {
      date: date.substring(5), // 只显示月-日
      weekday: t(`date.weekdays.${weekdayKeys[dayIndex]}`),
      visitors: p.predicted_count || 0,
      confidence: (p.confidence * 100).toFixed(1) + '%',
      trend: p.trend || ''
    }
  })

  if (loading) {
    return (
      <div style={{ textAlign: 'center', padding: '100px 0' }}>
        <Spin size="large" tip={t('common.loading')} />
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
                  title={t('analytics.hotspots.cardTitle')}
                  value={hotspots.length}
                  prefix={<FireOutlined />}
                  valueStyle={{ color: '#cf1322' }}
                />
              </Card>
            </Col>
            <Col span={12}>
              <Card>
                <Statistic
                  title={t('analytics.recommendations.title')}
                  value={recommendations.length}
                  prefix={<EnvironmentOutlined />}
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
                  title={t('analytics.hotspots.activeTitle')}
                  value={hotspots.length}
                  prefix={<FireOutlined />}
                  valueStyle={{ color: '#cf1322' }}
                />
              </Card>
            </Col>
            <Col span={6}>
              <Card>
                <Statistic
                  title={t('analytics.reports.totalReservations')}
                  value={statsData?.total_reservations || 0}
                  prefix={<CalendarOutlined />}
                  valueStyle={{ color: '#1890ff' }}
                />
              </Card>
            </Col>
            <Col span={6}>
              <Card>
                <Statistic
                  title={t('analytics.reports.recentVisitors')}
                  value={statsData?.total_visitors || 0}
                  prefix={<UserOutlined />}
                  valueStyle={{ color: '#3f8600' }}
                />
              </Card>
            </Col>
            <Col span={6}>
              <Card>
                <Statistic
                  title="Approval Rate"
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
        <Tabs.TabPane tab={<span><FireOutlined />{t('analytics.tabs.hotspots')}</span>} key="hotspots">
          <Card title={t('analytics.hotspots.title')} className="custom-card">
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
                <Empty description={t('analytics.hotspots.noData')} />
              )}
            </div>
          </Card>
        </Tabs.TabPane>

        {isStaff && (
          <Tabs.TabPane tab={<span><LineChartOutlined />{t('analytics.tabs.predictions')}</span>} key="predictions">
          <Card title={t('analytics.predictions.title')} className="custom-card">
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
                          const translatedTrend = translateTrend(data.trend)
                          return (
                            <div style={{ 
                              background: 'white', 
                              padding: '10px', 
                              border: '1px solid #ddd',
                              borderRadius: '4px'
                            }}>
                              <p><strong>{data.date} ({data.weekday})</strong></p>
                              <p>{t('analytics.predictions.predictedVisitors')}: {data.visitors}{t('analytics.predictions.people')}</p>
                              <p>{t('analytics.predictions.trend')}: <Tag color={
                                data.trend === '上升趋势' ? 'green' : 
                                data.trend === '下降趋势' ? 'red' : 'blue'
                              }>{translatedTrend}</Tag></p>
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
                      name={t('analytics.predictions.predictedCount')}
                      dot={{ r: 6 }}
                    />
                  </LineChart>
                </ResponsiveContainer>
                <div style={{ marginTop: 16, textAlign: 'center', color: '#666' }}>
                  {t('analytics.predictions.hint')}
                </div>
              </div>
            ) : (
              <Empty description={t('analytics.predictions.noData')} />
            )}
          </Card>
        </Tabs.TabPane>
        )}

        {isStaff && (
          <Tabs.TabPane tab={<span><BarChartOutlined />{t('analytics.tabs.reports')}</span>} key="reports">
            <div className="stats-report-container">
              <Card className="custom-card" style={{ marginBottom: '24px' }}>
                <Row gutter={16} align="middle">
                  <Col>
                    <span style={{ marginRight: '8px' }}>Date Range:</span>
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
                <Card title={t('analytics.reports.visitorTrend')} className="custom-card" loading={reportLoading}>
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
                          name={t('analytics.hotspots.visitors')}
                          strokeWidth={2}
                        />
                        <Line
                          type="monotone"
                          dataKey="reservation_count"
                          stroke="#4a9b8e"
                          name={t('analytics.hotspots.recentBookings')}
                          strokeWidth={2}
                        />
                      </LineChart>
                    </ResponsiveContainer>
                  ) : (
                    <Empty description={t('common.noData')} style={{ padding: '60px 0' }} />
                  )}
                </Card>
              </Col>

              <Col xs={24} lg={12}>
                <Card title={t('analytics.reports.locationDistribution')} className="custom-card" loading={reportLoading}>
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
                          label={(entry) => {
                            const name = i18n.language === 'en' && entry.location_name_en ? entry.location_name_en : entry.location_name;
                            return `${name} (${entry.reservation_count})`;
                          }}
                        >
                          {locationUsage.map((entry, index) => (
                            <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                          ))}
                        </Pie>
                        <Tooltip />
                      </PieChart>
                    </ResponsiveContainer>
                  ) : (
                    <Empty description={t('common.noData')} style={{ padding: '60px 0' }} />
                  )}
                </Card>
              </Col>
            </Row>

            {/* 访客签到统计 */}
            {checkinStats && (
              <Row gutter={[16, 16]} style={{ marginBottom: '24px' }}>
                <Col span={24}>
                  <Card 
                    title={t('analytics.reports.checkinStats')}
                    className="custom-card" 
                    loading={reportLoading}
                  >
                    {/* 签到率饼图 */}
                    <Row gutter={16}>
                      <Col xs={24} md={12}>
                        <div style={{ textAlign: 'center', marginBottom: '16px' }}>
                          <h4>{t('analytics.reports.checkinRateStats')}</h4>
                          <ResponsiveContainer width="100%" height={300}>
                            <PieChart>
                              <Pie
                                data={[
                                  { name: t('analytics.reports.checkedIn'), value: checkinStats.historical_total_checkins || 0, fill: '#52c41a' },
                                  { 
                                    name: t('analytics.reports.notCheckedIn'), 
                                    value: Math.max(0, (checkinStats.total_reservations || 0) - (checkinStats.historical_total_checkins || 0)),
                                    fill: '#d9d9d9' 
                                  }
                                ]}
                                cx="50%"
                                cy="50%"
                                labelLine={false}
                                label={({ name, percent }) => `${name}: ${(percent * 100).toFixed(1)}%`}
                                outerRadius={100}
                                dataKey="value"
                              >
                              </Pie>
                              <Tooltip />
                              <Legend />
                            </PieChart>
                          </ResponsiveContainer>
                        </div>
                      </Col>
                      <Col xs={24} md={12}>
                        <Row gutter={[16, 16]}>
                          <Col span={24}>
                            <Statistic
                              title={t('analytics.reports.totalReservations')}
                              value={checkinStats.total_reservations || 0}
                              prefix={<CalendarOutlined />}
                              valueStyle={{ color: '#1890ff', fontSize: '32px' }}
                            />
                          </Col>
                          <Col span={24}>
                            <Statistic
                              title={t('analytics.reports.checkedIn')}
                              value={checkinStats.historical_total_checkins || 0}
                              prefix={<UserOutlined />}
                              valueStyle={{ color: '#52c41a', fontSize: '28px' }}
                            />
                          </Col>
                          <Col span={24}>
                            <Statistic
                              title={t('analytics.reports.notCheckedIn')}
                              value={Math.max(0, (checkinStats.total_reservations || 0) - (checkinStats.historical_total_checkins || 0))}
                              prefix={<ClockCircleOutlined />}
                              valueStyle={{ color: '#8c8c8c', fontSize: '24px' }}
                            />
                          </Col>
                          <Col span={24}>
                            <div style={{ 
                              padding: '12px', 
                              background: '#f0f5ff', 
                              borderRadius: '4px',
                              textAlign: 'center'
                            }}>
                              <div style={{ fontSize: '14px', color: '#666', marginBottom: '4px' }}>{t('analytics.reports.checkinRate')}</div>
                              <div style={{ fontSize: '24px', color: '#1890ff', fontWeight: 'bold' }}>
                                {checkinStats.total_reservations > 0 
                                  ? ((checkinStats.historical_total_checkins / checkinStats.total_reservations) * 100).toFixed(1)
                                  : 0}%
                              </div>
                            </div>
                          </Col>
                        </Row>
                      </Col>
                    </Row>
                  </Card>
                </Col>
              </Row>
            )}
            </div>
          </Tabs.TabPane>
        )}

        {isVisitor && (
          <Tabs.TabPane tab={<span><RiseOutlined />{t('analytics.tabs.recommendations')}</span>} key="recommendations">
          <Card title={t('analytics.recommendations.cardTitle')} className="custom-card">
            {recommendations.length > 0 ? (
              <Table
                columns={recommendationColumns}
                dataSource={recommendations}
                rowKey="location_id"
                pagination={false}
                scroll={{ x: 'max-content' }}
              />
            ) : (
              <Empty description={t('analytics.recommendations.noData')} />
            )}
          </Card>
        </Tabs.TabPane>
        )}
      </Tabs>
    </div>
  )
}

export default Analytics

