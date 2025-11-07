import { useEffect, useState } from 'react'
import { Card, Table, Tag, Button, Space, Modal, message, Input, DatePicker, Select } from 'antd'
import { EditOutlined, DeleteOutlined, EyeOutlined, PlusOutlined } from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { reservationsAPI } from '../services/api'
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
      message.error('获取预约列表失败')
      setReservations([])
    } finally {
      setLoading(false)
    }
  }

  const handleCancel = (id) => {
    Modal.confirm({
      title: '确认取消',
      content: '确定要取消这个预约吗？',
      okText: '确认',
      cancelText: '取消',
      onOk: async () => {
        try {
          await reservationsAPI.cancelReservation(id)
          message.success('预约已取消')
          fetchReservations()
        } catch (error) {
          message.error('取消预约失败')
        }
      },
    })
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
      title: 'ID',
      dataIndex: 'reservation_id',
      key: 'reservation_id',
      width: 80,
    },
    {
      title: '预约日期',
      dataIndex: 'visit_date',
      key: 'visit_date',
      render: (date) => dayjs(date).format('YYYY-MM-DD'),
    },
    {
      title: '时间段',
      key: 'time',
      render: (_, record) => `${record.start_time} - ${record.end_time}`,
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
      title: '创建时间',
      dataIndex: 'created_at',
      key: 'created_at',
      render: (date) => dayjs(date).format('YYYY-MM-DD HH:mm'),
    },
    {
      title: '操作',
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
            详情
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
                编辑
              </Button>
              <Button
                type="link"
                danger
                icon={<DeleteOutlined />}
                onClick={() => handleCancel(record.reservation_id)}
              >
                取消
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
        title="我的预约"
        className="custom-card"
        extra={
          <Button
            type="primary"
            icon={<PlusOutlined />}
            onClick={() => navigate('/dashboard/reservations/create')}
          >
            创建新预约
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
        title="预约详情"
        open={detailModalVisible}
        onCancel={() => setDetailModalVisible(false)}
        footer={[
          <Button key="close" onClick={() => setDetailModalVisible(false)}>
            关闭
          </Button>,
        ]}
        width={600}
      >
        {selectedReservation && (
          <div style={{ lineHeight: '2' }}>
            <p><strong>预约ID：</strong>{selectedReservation.reservation_id}</p>
            <p><strong>访问日期：</strong>{dayjs(selectedReservation.visit_date).format('YYYY-MM-DD')}</p>
            <p><strong>时间段：</strong>{selectedReservation.start_time} - {selectedReservation.end_time}</p>
            <p><strong>地点：</strong>{selectedReservation.location_name}</p>
            <p><strong>访客人数：</strong>{selectedReservation.visitor_count}</p>
            <p><strong>访问目的：</strong>{selectedReservation.visit_purpose}</p>
            <p><strong>状态：</strong>{getStatusTag(selectedReservation.status)}</p>
            <p><strong>创建时间：</strong>{dayjs(selectedReservation.created_at).format('YYYY-MM-DD HH:mm:ss')}</p>
            {selectedReservation.admin_comment && (
              <p><strong>管理员备注：</strong>{selectedReservation.admin_comment}</p>
            )}
          </div>
        )}
      </Modal>
    </div>
  )
}

export default MyReservations

