import { useEffect, useState } from 'react'
import { Card, List, Badge, Button, Empty, Tag, message } from 'antd'
import { BellOutlined, CheckCircleOutlined } from '@ant-design/icons'
import { notificationsAPI } from '../services/api'
import { useTranslation } from 'react-i18next'
import dayjs from 'dayjs'
import relativeTime from 'dayjs/plugin/relativeTime'
import 'dayjs/locale/zh-cn'
import 'dayjs/locale/en'

dayjs.extend(relativeTime)

function Notifications() {
  const [loading, setLoading] = useState(false)
  const [notifications, setNotifications] = useState([])
  const { t, i18n } = useTranslation()

  // 根据当前语言设置dayjs locale
  useEffect(() => {
    dayjs.locale(i18n.language === 'en' ? 'en' : 'zh-cn')
  }, [i18n.language])

  useEffect(() => {
    fetchNotifications()
  }, [])

  const fetchNotifications = async () => {
    setLoading(true)
    try {
      const response = await notificationsAPI.getNotifications()
      const data = Array.isArray(response.data) ? response.data : (response.data?.items || [])
      setNotifications(data)
    } catch (error) {
      message.error(t('notifications.fetchFailed'))
      setNotifications([])
    } finally {
      setLoading(false)
    }
  }

  const handleMarkAsRead = async (notificationId) => {
    try {
      await notificationsAPI.markAsRead(notificationId)
      setNotifications(notifications.map(n =>
        n.notification_id === notificationId ? { ...n, is_read: 1 } : n
      ))
      message.success(t('notifications.markReadSuccess'))
    } catch (error) {
      message.error(t('common.error'))
    }
  }

  const handleMarkAllAsRead = async () => {
    try {
      await notificationsAPI.markAllAsRead()
      setNotifications(notifications.map(n => ({ ...n, is_read: 1 })))
      message.success(t('notifications.markAllReadSuccess'))
    } catch (error) {
      message.error(t('common.error'))
    }
  }

  const unreadCount = Array.isArray(notifications) ? notifications.filter(n => !n.is_read).length : 0

  const getNotificationIcon = (type) => {
    const colors = {
      reservation_status: '#1890ff',
      system: '#52c41a',
      reminder: '#faad14',
    }
    return <BellOutlined style={{ color: colors[type] || '#999' }} />
  }

  return (
    <div className="slide-up page-container">
      <Card
        title={
          <span>
            <Badge count={unreadCount} offset={[10, 0]}>
              <BellOutlined style={{ marginRight: '8px' }} />
              {t('notifications.title')}
            </Badge>
          </span>
        }
        className="custom-card"
        extra={
          unreadCount > 0 && (
            <Button
              type="link"
              icon={<CheckCircleOutlined />}
              onClick={handleMarkAllAsRead}
            >
              {t('notifications.markAllRead')}
            </Button>
          )
        }
      >
        {notifications.length === 0 ? (
          <Empty description={t('notifications.noNotifications')} />
        ) : (
          <List
            itemLayout="horizontal"
            dataSource={notifications}
            loading={loading}
            pagination={{
              pageSize: 10,
              showSizeChanger: false,
              showTotal: (total) => t('notifications.total', { count: total }),
            }}
            renderItem={(item) => (
              <List.Item
                style={{
                  background: item.is_read ? '#fafafa' : '#f0f5ff',
                  padding: '16px',
                  borderRadius: '8px',
                  marginBottom: '8px',
                  opacity: item.is_read ? 0.7 : 1,
                  border: item.is_read ? '1px solid #e8e8e8' : '1px solid #d6e4ff',
                }}
                actions={[
                  !item.is_read && (
                    <Button
                      type="link"
                      size="small"
                      onClick={() => handleMarkAsRead(item.notification_id)}
                    >
                      {t('notifications.markAsRead')}
                    </Button>
                  ),
                ]}
              >
                <List.Item.Meta
                  avatar={getNotificationIcon(item.notification_type)}
                  title={
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <span style={{ color: item.is_read ? '#999' : '#000' }}>
                        {item.title}
                      </span>
                      {!item.is_read && <Badge status="processing" />}
                      {item.is_read && <Tag color="default" style={{ fontSize: '10px' }}>{t('notifications.read')}</Tag>}
                    </div>
                  }
                  description={
                    <div>
                      <p style={{ marginBottom: '8px', color: item.is_read ? '#999' : '#000' }}>
                        {item.message}
                      </p>
                      <span style={{ color: '#999', fontSize: '12px' }}>
                        {dayjs(item.created_at).fromNow()}
                      </span>
                    </div>
                  }
                />
              </List.Item>
            )}
          />
        )}
      </Card>
    </div>
  )
}

export default Notifications

