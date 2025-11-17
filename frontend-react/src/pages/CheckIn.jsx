import { useState, useEffect } from 'react'
import { Card, Button, message, Result, Descriptions, Alert, Tag, List, Empty, Spin } from 'antd'
import { LoginOutlined, ScanOutlined, ClockCircleOutlined, EnvironmentOutlined } from '@ant-design/icons'
import { checkinAPI } from '../services/api'
import { useTranslation } from 'react-i18next'
import dayjs from 'dayjs'

function CheckIn() {
  const [loading, setLoading] = useState(false)
  const [availableReservations, setAvailableReservations] = useState([])
  const [checkinResult, setCheckinResult] = useState(null)
  const [fetchingList, setFetchingList] = useState(true)
  const { t } = useTranslation()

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
      message.error(t('checkin.fetchFailed'))
      setAvailableReservations([])
    } finally {
      setFetchingList(false)
    }
  }

  const handleCheckin = async (reservationId) => {
    setLoading(true)
    try {
      const response = await checkinAPI.checkin({ reservation_id: reservationId })
      message.success(response.message || t('checkin.success'))
      setCheckinResult(response.data)
      // 重新获取可签到列表
      fetchAvailableCheckins()
    } catch (error) {
      const errorMsg = error.response?.data?.message || t('checkin.failed')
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
            <span>{t('checkin.title')}</span>
          </div>
        }
        className="custom-card"
      >
        {!checkinResult && (
          <>
            <Alert
              message={t('checkin.instructions')}
              description={
                <div>
                  <p>{t('checkin.instruction1')}</p>
                  <p>{t('checkin.instruction2')}</p>
                  <p>{t('checkin.instruction3')}</p>
                </div>
              }
              type="info"
              showIcon
              style={{ marginBottom: 24 }}
            />

            {fetchingList ? (
              <div style={{ textAlign: 'center', padding: '60px 0' }}>
                <Spin size="large" tip={t('common.loading')} />
              </div>
            ) : availableReservations.length === 0 ? (
              <Empty
                description={t('checkin.noReservations')}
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
                        {t('checkin.checkinButton')}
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
                            <Tag color="blue">{t('checkin.reservationId')}: {item.reservation_id}</Tag>
                            <Tag color="green">{t('checkin.visitorCount')}: {item.visitor_count}{t('checkin.people')}</Tag>
                          </div>
                          <div style={{ color: '#666', fontSize: 13 }}>
                            {t('checkin.purpose')}: {item.purpose}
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
            title={t('checkin.successTitle')}
            subTitle={t('checkin.welcomeMessage')}
            extra={
              <>
                <Descriptions bordered column={1} style={{ marginTop: 16, marginBottom: 24 }}>
                  <Descriptions.Item label={t('checkin.reservationNumber')}>
                    {checkinResult.reservation_id}
                  </Descriptions.Item>
                  <Descriptions.Item label={t('checkin.visitorName')}>
                    {checkinResult.visitor_name}
                  </Descriptions.Item>
                  <Descriptions.Item label={t('checkin.location')}>
                    {checkinResult.location_name}
                  </Descriptions.Item>
                  <Descriptions.Item label={t('checkin.timeSlot')}>
                    {checkinResult.visit_time_start} - {checkinResult.visit_time_end}
                  </Descriptions.Item>
                  <Descriptions.Item label={t('checkin.checkinTime')}>
                    <Tag color="green">
                      {dayjs(checkinResult.checkin_time).format('YYYY-MM-DD HH:mm:ss')}
                    </Tag>
                  </Descriptions.Item>
                </Descriptions>
                <Button type="primary" onClick={handleReset} size="large">
                  {t('checkin.return')}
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
