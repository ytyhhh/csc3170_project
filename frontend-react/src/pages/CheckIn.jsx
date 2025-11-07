import { useState, useEffect } from 'react'
import { Card, Button, message, Result, Descriptions, Alert, Tag, List, Empty, Spin } from 'antd'
import { LoginOutlined, ScanOutlined, ClockCircleOutlined, EnvironmentOutlined } from '@ant-design/icons'
import { checkinAPI } from '../services/api'
import dayjs from 'dayjs'

function CheckIn() {
  const [loading, setLoading] = useState(false)
  const [availableReservations, setAvailableReservations] = useState([])
  const [checkinResult, setCheckinResult] = useState(null)
  const [fetchingList, setFetchingList] = useState(true)

  useEffect(() => {
    fetchAvailableCheckins()
  }, [])

  const fetchAvailableCheckins = async () => {
    setFetchingList(true)
    try {
      const response = await checkinAPI.getAvailableCheckins()
      setAvailableReservations(response.data || [])
    } catch (error) {
      console.error('获取可签到预约失败:', error)
      message.error('获取可签到预约失败')
      setAvailableReservations([])
    } finally {
      setFetchingList(false)
    }
  }

  const handleCheckin = async (reservationId) => {
    setLoading(true)
    try {
      const response = await checkinAPI.checkin({ reservation_id: reservationId })
      message.success(response.message || '✅ 签到成功！')
      setCheckinResult(response.data)
      // 重新获取可签到列表
      fetchAvailableCheckins()
    } catch (error) {
      const errorMsg = error.response?.data?.message || '签到失败'
      message.error(errorMsg)
    } finally {
      setLoading(false)
    }
  }

  const handleReset = () => {
    setCheckinResult(null)
  }

  return (
    <div className="slide-up page-container">
      <Card
        title={
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <ScanOutlined />
            <span>访客签到</span>
          </div>
        }
        className="custom-card"
      >
        {!checkinResult && (
          <>
            <Alert
              message="签到说明"
              description={
                <div>
                  <p>1. 以下是您今天可以签到的预约</p>
                  <p>2. 点击对应预约的"签到"按钮即可完成签到</p>
                  <p>3. 每个预约只能签到一次</p>
                </div>
              }
              type="info"
              showIcon
              style={{ marginBottom: 24 }}
            />

            {fetchingList ? (
              <div style={{ textAlign: 'center', padding: '60px 0' }}>
                <Spin size="large" tip="加载中..." />
              </div>
            ) : availableReservations.length === 0 ? (
              <Empty
                description="今天没有可签到的预约"
                style={{ padding: '60px 0' }}
              />
            ) : (
              <List
                dataSource={availableReservations}
                renderItem={(item) => (
                  <List.Item
                    key={item.reservation_id}
                    style={{
                      background: '#fafafa',
                      padding: '20px',
                      borderRadius: '8px',
                      marginBottom: '16px',
                      border: '1px solid #e8e8e8',
                    }}
                    actions={[
                      <Button
                        key="checkin"
                        type="primary"
                        icon={<LoginOutlined />}
                        onClick={() => handleCheckin(item.reservation_id)}
                        loading={loading}
                        size="large"
                      >
                        签到
                      </Button>,
                    ]}
                  >
                    <List.Item.Meta
                      avatar={
                        <EnvironmentOutlined
                          style={{ fontSize: 32, color: '#1890ff' }}
                        />
                      }
                      title={
                        <div style={{ fontSize: 18, fontWeight: 'bold' }}>
                          {item.location_name}
                        </div>
                      }
                      description={
                        <div style={{ marginTop: 8 }}>
                          <div style={{ marginBottom: 8 }}>
                            <ClockCircleOutlined style={{ marginRight: 8 }} />
                            <span style={{ fontSize: 14 }}>
                              {item.visit_time_start} - {item.visit_time_end}
                            </span>
                          </div>
                          <div style={{ marginBottom: 8 }}>
                            <Tag color="blue">预约ID: {item.reservation_id}</Tag>
                            <Tag color="green">访客人数: {item.visitor_count}人</Tag>
                          </div>
                          <div style={{ color: '#666', fontSize: 13 }}>
                            访问目的: {item.purpose}
                          </div>
                        </div>
                      }
                    />
                  </List.Item>
                )}
              />
            )}
          </>
        )}

        {checkinResult && (
          <Result
            status="success"
            title="签到成功！"
            subTitle="欢迎您的到来"
            extra={
              <>
                <Descriptions bordered column={1} style={{ marginTop: 16, marginBottom: 24 }}>
                  <Descriptions.Item label="预约编号">
                    {checkinResult.reservation_id}
                  </Descriptions.Item>
                  <Descriptions.Item label="访客姓名">
                    {checkinResult.visitor_name}
                  </Descriptions.Item>
                  <Descriptions.Item label="访问地点">
                    {checkinResult.location_name}
                  </Descriptions.Item>
                  <Descriptions.Item label="预约时段">
                    {checkinResult.visit_time_start} - {checkinResult.visit_time_end}
                  </Descriptions.Item>
                  <Descriptions.Item label="签到时间">
                    <Tag color="green">
                      {dayjs(checkinResult.checkin_time).format('YYYY-MM-DD HH:mm:ss')}
                    </Tag>
                  </Descriptions.Item>
                </Descriptions>
                <Button type="primary" onClick={handleReset} size="large">
                  返回
                </Button>
              </>
            }
          />
        )}
      </Card>
    </div>
  )
}

export default CheckIn
