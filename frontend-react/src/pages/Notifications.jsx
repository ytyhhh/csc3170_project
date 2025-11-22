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

  // 地点中英文映射
  const locationNameMap = {
    '道远楼': 'Daoyuan Building',
    '教学楼': 'Teaching Building',
    '会议楼': 'Conference Building',
    '图书馆': 'Library',
    '体育馆': 'Gymnasium',
    '科研楼': 'Research Building',
    '薯塔': 'Potato Tower',
    '逸夫书院': 'Yifu College',
    '上园': 'Upper Campus',
    '音乐学院': 'Music Academy',
    '医学院': 'Medical School'
  }

  // 翻译地点名称
  const translateLocationName = (chineseName) => {
    return locationNameMap[chineseName] || chineseName
  }

  // 翻译通知标题和消息
  const translateNotification = (title, message) => {
    if (i18n.language === 'zh') {
      return { title, message }
    }

    // 预约已批准
    if (title.includes('预约已批准')) {
      const dateMatch = message.match(/访问日期：(.+?)\n/)
      const locationMatch = message.match(/地点：(.+?)\n/)
      const commentMatch = message.match(/审批意见：(.+)$/)
      
      const locationName = locationMatch ? translateLocationName(locationMatch[1]) : ''
      const comment = commentMatch ? (commentMatch[1] === '无' ? 'None' : commentMatch[1]) : 'None'
      
      return {
        title: 'Reservation Approved ✅',
        message: `Your reservation has been approved!\nVisit Date: ${dateMatch ? dateMatch[1] : ''}\nLocation: ${locationName}\nComment: ${comment}`
      }
    }

    // 预约已拒绝
    if (title.includes('预约已拒绝')) {
      const dateMatch = message.match(/访问日期：(.+?)\n/)
      const locationMatch = message.match(/地点：(.+?)\n/)
      const reasonMatch = message.match(/拒绝原因：(.+)$/)
      
      const locationName = locationMatch ? translateLocationName(locationMatch[1]) : ''
      const reason = reasonMatch ? (reasonMatch[1] === '无' ? 'None' : reasonMatch[1]) : 'None'
      
      return {
        title: 'Reservation Denied ❌',
        message: `We're sorry, your reservation was not approved.\nVisit Date: ${dateMatch ? dateMatch[1] : ''}\nLocation: ${locationName}\nReason: ${reason}`
      }
    }

    // 预约提醒
    if (title.includes('预约提醒')) {
      const dateMatch = message.match(/访问日期：(.+?)\n/)
      const timeMatch = message.match(/访问时间：(.+?)\n/)
      const locationMatch = message.match(/地点：(.+?)\n/)
      
      const locationName = locationMatch ? translateLocationName(locationMatch[1]) : ''
      
      return {
        title: 'Reservation Reminder 🔔',
        message: `You have an upcoming reservation!\nVisit Date: ${dateMatch ? dateMatch[1] : ''}\nTime: ${timeMatch ? timeMatch[1] : ''}\nLocation: ${locationName}\nPlease arrive on time.`
      }
    }

    // 新预约申请
    if (title.includes('新预约申请')) {
      const visitorMatch = message.match(/访客 (.+?) 提交了/)
      const dateMatch = message.match(/访问日期：(.+?)\n/)
      const timeMatch = message.match(/访问时间：(.+?)\n/)
      const locationMatch = message.match(/地点：(.+?)\n/)
      const countMatch = message.match(/访客人数：(.+?)\n/)
      
      const locationName = locationMatch ? translateLocationName(locationMatch[1]) : ''
      
      return {
        title: 'New Reservation Request 📋',
        message: `Visitor ${visitorMatch ? visitorMatch[1] : ''} submitted a new reservation\nVisit Date: ${dateMatch ? dateMatch[1] : ''}\nTime: ${timeMatch ? timeMatch[1] : ''}\nLocation: ${locationName}\nVisitors: ${countMatch ? countMatch[1] : ''}\nPlease review.`
      }
    }

    // 默认返回原文
    return { title, message }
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
            renderItem={(item) => {
              const { title, message } = translateNotification(item.title, item.message)
              return (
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
                          {title}
                        </span>
                        {!item.is_read && <Badge status="processing" />}
                        {item.is_read && <Tag color="default" style={{ fontSize: '10px' }}>{t('notifications.read')}</Tag>}
                      </div>
                    }
                    description={
                      <div>
                        <p style={{ marginBottom: '8px', color: item.is_read ? '#999' : '#000', whiteSpace: 'pre-line' }}>
                          {message}
                        </p>
                        <span style={{ color: '#999', fontSize: '12px' }}>
                          {dayjs(item.created_at).fromNow()}
                        </span>
                      </div>
                    }
                  />
                </List.Item>
              )
            }}
          />
        )}
      </Card>
    </div>
  )
}

export default Notifications

