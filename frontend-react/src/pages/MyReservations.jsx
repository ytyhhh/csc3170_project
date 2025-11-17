import { useEffect, useState } from 'react'
import { Card, Table, Tag, Button, Space, Modal, message, Input, DatePicker, Select } from 'antd'
import { EditOutlined, DeleteOutlined, EyeOutlined, PlusOutlined } from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { reservationsAPI } from '../services/api'
import { useTranslation } from 'react-i18next'
import dayjs from 'dayjs'

const { TextArea } = Input
const { Option } = Select

function MyReservations() {
  const [loading, setLoading] = useState(false)
  const [reservations, setReservations] = useState([])
  const [detailModalVisible, setDetailModalVisible] = useState(false)
  const [editModalVisible, setEditModalVisible] = useState(false)
  const [selectedReservation, setSelectedReservation] = useState(null)
  const navigate = useNavigate()
  const { t, i18n } = useTranslation()

  useEffect(() => {
    fetchReservations()
  }, [])

  const fetchReservations = async () => {
    setLoading(true)
    try {
      const response = await reservationsAPI.getMyReservations()
      // 处理不同的响应格式
      const data = Array.isArray(response.data) 
        ? response.data 
        : (response.data?.items || [])
      setReservations(data)
    } catch (error) {
      message.error(t('reservations.fetchFailed') || '获取预约列表失败')
      setReservations([])
    } finally {
      setLoading(false)
    }
  }

  const handleCancel = (id) => {
    Modal.confirm({
      title: t('reservations.cancelConfirm'),
      content: t('reservations.cancelConfirm'),
      okText: t('common.confirm'),
      cancelText: t('common.cancel'),
      onOk: async () => {
        try {
          await reservationsAPI.cancelReservation(id)
          message.success(t('reservations.cancelSuccess'))
          fetchReservations()
        } catch (error) {
          message.error(t('reservations.cancelFailed'))
        }
      },
    })
  }

  const getStatusTag = (status) => {
    const statusConfig = {
      pending: { color: 'orange', text: t('reservations.status_pending') },
      approved: { color: 'green', text: t('reservations.status_approved') },
      denied: { color: 'red', text: t('reservations.status_denied') },
      completed: { color: 'blue', text: t('reservations.status_completed') },
      cancelled: { color: 'default', text: t('reservations.status_cancelled') },
    }
    const config = statusConfig[status] || { color: 'default', text: status }
    return <Tag color={config.color}>{config.text}</Tag>
  }

  const columns = [
    {
      title: t('reservations.reservationId'),
      dataIndex: 'reservation_id',
      key: 'reservation_id',
      width: 80,
    },
    {
      title: t('reservations.visitDate'),
      dataIndex: 'visit_date',
      key: 'visit_date',
      render: (date) => dayjs(date).format('YYYY-MM-DD'),
    },
    {
      title: t('reservations.timeSlot'),
      key: 'time',
      render: (_, record) => `${record.start_time} - ${record.end_time}`,
    },
    {
      title: t('reservations.location'),
      dataIndex: 'location_name',
      key: 'location_name',
      render: (text, record) => (
        i18n.language === 'en' && record.location_name_en ? record.location_name_en : text
      )
    },
    {
      title: t('reservations.visitorCount'),
      dataIndex: 'visitor_count',
      key: 'visitor_count',
    },
    {
      title: t('reservations.status'),
      dataIndex: 'status',
      key: 'status',
      render: (status) => getStatusTag(status),
    },
    {
      title: t('common.createTime') || '创建时间',
      dataIndex: 'created_at',
      key: 'created_at',
      render: (date) => dayjs(date).format('YYYY-MM-DD HH:mm'),
    },
    {
      title: t('reservations.actions'),
      key: 'action',
      fixed: 'right',
      width: 180,
      render: (_, record) => (
        <Space size="small">
          <Button
            type="link"
            icon={<EyeOutlined />}
            onClick={() => {
              setSelectedReservation(record)
              setDetailModalVisible(true)
            }}
          >
            {t('common.detail') || '详情'}
          </Button>
          {record.status === 'pending' && (
            <>
              <Button
                type="link"
                icon={<EditOutlined />}
                onClick={() => {
                  setSelectedReservation(record)
                  setEditModalVisible(true)
                }}
              >
                {t('common.edit')}
              </Button>
              <Button
                type="link"
                danger
                icon={<DeleteOutlined />}
                onClick={() => handleCancel(record.reservation_id)}
              >
                {t('reservations.cancel')}
              </Button>
            </>
          )}
        </Space>
      ),
    },
  ]

  return (
    <div className="slide-up page-container">
      <Card
        title={t('reservations.myReservations')}
        className="custom-card"
        extra={
          <Button
            type="primary"
            icon={<PlusOutlined />}
            onClick={() => navigate('/dashboard/reservations/create')}
          >
            {t('dashboard.createReservation')}
          </Button>
        }
      >
        <Table
          columns={columns}
          dataSource={reservations}
          rowKey="reservation_id"
          loading={loading}
          scroll={{ x: 'max-content' }}
          pagination={{
            showSizeChanger: true,
            showTotal: (total) => `共 ${total} 条`,
            responsive: true,
          }}
        />
      </Card>

      {/* 详情模态框 */}
      <Modal
        title={t('common.detail')}
        open={detailModalVisible}
        onCancel={() => setDetailModalVisible(false)}
        footer={[
          <Button key="close" onClick={() => setDetailModalVisible(false)}>
            {t('common.cancel')}
          </Button>,
        ]}
        width={600}
      >
        {selectedReservation && (
          <div style={{ lineHeight: '2' }}>
            <p><strong>{t('reservations.reservationId')}：</strong>{selectedReservation.reservation_id}</p>
            <p><strong>{t('reservations.visitDate')}：</strong>{dayjs(selectedReservation.visit_date).format('YYYY-MM-DD')}</p>
            <p><strong>{t('reservations.timeSlot')}：</strong>{selectedReservation.start_time} - {selectedReservation.end_time}</p>
            <p><strong>{t('reservations.location')}：</strong>
              {i18n.language === 'en' && selectedReservation.location_name_en 
                ? selectedReservation.location_name_en 
                : selectedReservation.location_name}
            </p>
            <p><strong>{t('reservations.visitorCount')}：</strong>{selectedReservation.visitor_count}</p>
            <p><strong>{t('reservations.purpose')}：</strong>{selectedReservation.visit_purpose}</p>
            <p><strong>{t('reservations.status')}：</strong>{getStatusTag(selectedReservation.status)}</p>
            <p><strong>{t('common.createTime')}：</strong>{dayjs(selectedReservation.created_at).format('YYYY-MM-DD HH:mm:ss')}</p>
            {selectedReservation.admin_comment && (
              <p><strong>{t('admin.comment')}：</strong>{selectedReservation.admin_comment}</p>
            )}
          </div>
        )}
      </Modal>
    </div>
  )
}

export default MyReservations

