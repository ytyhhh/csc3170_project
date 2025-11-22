import { useEffect, useState } from 'react'
import { Card, Table, Tag, Button, Space, Modal, Input, message, Select, DatePicker } from 'antd'
import { CheckOutlined, CloseOutlined, EyeOutlined, FilterOutlined, UserDeleteOutlined } from '@ant-design/icons'
import { useLocation, useNavigate } from 'react-router-dom'
import { adminAPI, blacklistAPI } from '../../services/api'
import { useTranslation } from 'react-i18next'
import dayjs from 'dayjs'
import './AdminReservations.css'

const { TextArea } = Input
const { Option } = Select
const { RangePicker } = DatePicker

function AdminReservations() {
  const { t, i18n } = useTranslation()
  const location = useLocation()
  const navigate = useNavigate()
  
  // 从URL读取初始筛选状态
  const getInitialFilter = () => {
    const searchParams = new URLSearchParams(location.search)
    const status = searchParams.get('status')
    return (status && ['all', 'pending', 'approved', 'denied', 'completed'].includes(status)) 
      ? status 
      : 'all'
  }
  
  const [loading, setLoading] = useState(false)
  const [reservations, setReservations] = useState([])
  const [detailModalVisible, setDetailModalVisible] = useState(false)
  const [approveModalVisible, setApproveModalVisible] = useState(false)
  const [denyModalVisible, setDenyModalVisible] = useState(false)
  const [blacklistModalVisible, setBlacklistModalVisible] = useState(false)
  const [selectedReservation, setSelectedReservation] = useState(null)
  const [adminComment, setAdminComment] = useState('')
  const [statusFilter, setStatusFilter] = useState(getInitialFilter())
  const [blacklistReason, setBlacklistReason] = useState('')
  const [banUntil, setBanUntil] = useState(null)

  // 监听URL变化，更新筛选状态
  useEffect(() => {
    const searchParams = new URLSearchParams(location.search)
    const status = searchParams.get('status')
    const newFilter = (status && ['all', 'pending', 'approved', 'denied', 'completed'].includes(status)) 
      ? status 
      : 'all'
    if (newFilter !== statusFilter) {
      setStatusFilter(newFilter)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [location.search])

  // 监听筛选条件变化，重新获取数据
  useEffect(() => {
    fetchReservations()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter])

  const fetchReservations = async () => {
    setLoading(true)
    try {
      let response
      if (statusFilter === 'pending') {
        response = await adminAPI.getPendingReservations()
      } else {
        const params = statusFilter !== 'all' ? { status: statusFilter } : {}
        response = await adminAPI.getAllReservations(params)
      }
      // 处理不同的响应格式
      const data = Array.isArray(response.data) 
        ? response.data 
        : (response.data?.items || [])
      setReservations(data)
    } catch (error) {
      console.error('获取预约列表失败:', error)
      message.error(t('admin.reservations.fetchFailed') + ': ' + (error.response?.data?.message || error.message))
      setReservations([])
    } finally {
      setLoading(false)
    }
  }

  const handleApprove = async () => {
    if (!selectedReservation) return
    try {
      await adminAPI.approveReservation(selectedReservation.reservation_id, {
        admin_comment: adminComment
      })
      message.success(t('admin.reservations.approveSuccess'))
      setApproveModalVisible(false)
      setAdminComment('')
      fetchReservations()
    } catch (error) {
      message.error(t('admin.reservations.approveFailed'))
    }
  }

  const handleDeny = async () => {
    if (!selectedReservation || !adminComment.trim()) {
      message.warning(t('admin.reservations.fillDenyReason'))
      return
    }
    try {
      await adminAPI.denyReservation(selectedReservation.reservation_id, {
        admin_comment: adminComment
      })
      message.success(t('admin.reservations.denySuccess'))
      setDenyModalVisible(false)
      setAdminComment('')
      fetchReservations()
    } catch (error) {
      message.error(t('admin.reservations.denyFailed'))
    }
  }

  const handleAddToBlacklist = async () => {
    if (!selectedReservation) return
    if (!blacklistReason.trim()) {
      message.warning(t('admin.reservations.fillBlacklistReason'))
      return
    }
    try {
      await blacklistAPI.addToBlacklist({
        user_id: selectedReservation.visitor_id,
        reason: blacklistReason,
        ban_until: banUntil ? banUntil.toISOString() : null,
      })
      message.success(t('admin.reservations.blacklistSuccess'))
      setBlacklistModalVisible(false)
      setDetailModalVisible(false)
      setBlacklistReason('')
      setBanUntil(null)
      fetchReservations()
    } catch (error) {
      message.error('添加失败: ' + (error.response?.data?.message || error.message))
    }
  }

  const getStatusTag = (status) => {
    const statusConfig = {
      pending: { color: 'orange', text: t('admin.reservations.filter.pending') },
      approved: { color: 'green', text: t('admin.reservations.filter.approved') },
      denied: { color: 'red', text: t('admin.reservations.filter.denied') },
      completed: { color: 'blue', text: t('admin.reservations.filter.completed') },
      cancelled: { color: 'default', text: t('common.cancel') },
    }
    const config = statusConfig[status] || { color: 'default', text: status }
    return <Tag color={config.color}>{config.text}</Tag>
  }

  const columns = [
    {
      title: t('admin.reservations.columns.reservationId'),
      dataIndex: 'reservation_id',
      key: 'reservation_id',
      width: 70,
    },
    {
      title: t('admin.reservations.columns.username'),
      dataIndex: 'username',
      key: 'username',
    },
    {
      title: t('common.phone'),
      dataIndex: 'phone',
      key: 'phone',
    },
    {
      title: t('admin.reservations.columns.visitDate'),
      dataIndex: 'visit_date',
      key: 'visit_date',
      render: (date) => dayjs(date).format('YYYY-MM-DD'),
    },
    {
      title: t('admin.reservations.columns.time'),
      key: 'time',
      render: (_, record) => `${record.start_time} - ${record.end_time}`,
    },
    {
      title: t('admin.reservations.columns.location'),
      key: 'location_name',
      render: (_, record) => {
        const isEnglish = i18n.language === 'en'
        return isEnglish && record.location_name_en ? record.location_name_en : record.location_name
      },
    },
    {
      title: t('admin.reservations.columns.visitorCount'),
      dataIndex: 'visitor_count',
      key: 'visitor_count',
      width: 70,
    },
    {
      title: t('admin.reservations.columns.status'),
      dataIndex: 'status',
      key: 'status',
      render: (status) => getStatusTag(status),
    },
    {
      title: t('common.createTime'),
      dataIndex: 'created_at',
      key: 'created_at',
      render: (date) => dayjs(date).format('MM-DD HH:mm'),
    },
    {
      title: t('admin.reservations.columns.actions'),
      key: 'action',
      fixed: 'right',
      width: 200,
      render: (_, record) => (
        <Space size="small">
          <Button
            type="link"
            size="small"
            icon={<EyeOutlined />}
            onClick={() => {
              setSelectedReservation(record)
              setDetailModalVisible(true)
            }}
          >
            {t('admin.reservations.actions.detail')}
          </Button>
          {record.status === 'pending' && (
            <>
              <Button
                type="link"
                size="small"
                icon={<CheckOutlined />}
                style={{ color: '#52c41a' }}
                onClick={() => {
                  setSelectedReservation(record)
                  setApproveModalVisible(true)
                }}
              >
                {t('admin.reservations.actions.approve')}
              </Button>
              <Button
                type="link"
                size="small"
                danger
                icon={<CloseOutlined />}
                onClick={() => {
                  setSelectedReservation(record)
                  setDenyModalVisible(true)
                }}
              >
                {t('admin.reservations.actions.deny')}
              </Button>
            </>
          )}
        </Space>
      ),
    },
  ]

  return (
    <div className="slide-up page-container admin-reservations-container">
      <Card
        title="预约管理"
        className="custom-card"
        extra={
          <Space>
            <Select
              value={statusFilter}
              onChange={(value) => {
                setStatusFilter(value)
                // 更新URL参数
                const searchParams = new URLSearchParams(location.search)
                if (value === 'all') {
                  searchParams.delete('status')
                } else {
                  searchParams.set('status', value)
                }
                const newSearch = searchParams.toString()
                navigate({
                  pathname: location.pathname,
                  search: newSearch ? `?${newSearch}` : ''
                }, { replace: true })
              }}
              style={{ width: 120 }}
            >
              <Option value="all">全部</Option>
              <Option value="pending">待审批</Option>
              <Option value="approved">已批准</Option>
              <Option value="denied">已拒绝</Option>
              <Option value="completed">已完成</Option>
            </Select>
            <Button icon={<FilterOutlined />}>高级筛选</Button>
          </Space>
        }
      >
        <div className="admin-reservations-table-container">
          <Table
            columns={columns}
            dataSource={reservations}
            rowKey="reservation_id"
            loading={loading}
            scroll={{ x: 'max-content' }}
            pagination={{
              showSizeChanger: true,
              showTotal: (total) => `共 ${total} 条`,
              defaultPageSize: 20,
              responsive: true,
            }}
          />
        </div>
      </Card>

      {/* 详情模态框 */}
      <Modal
        title={t('admin.reservations.modal.detailTitle')}
        open={detailModalVisible}
        onCancel={() => setDetailModalVisible(false)}
        footer={
          <Space>
            <Button
              danger
              icon={<UserDeleteOutlined />}
              onClick={() => {
                setBlacklistModalVisible(true)
              }}
            >
              {t('admin.reservations.actions.addToBlacklist')}
            </Button>
            <Button onClick={() => setDetailModalVisible(false)}>
              {t('common.cancel')}
            </Button>
          </Space>
        }
        width={600}
      >
        {selectedReservation && (
          <div style={{ lineHeight: '2.2' }}>
            <p><strong>{t('admin.reservations.columns.reservationId')}：</strong>{selectedReservation.reservation_id}</p>
            <p><strong>{t('admin.reservations.columns.username')}：</strong>{selectedReservation.username}</p>
            <p><strong>{t('common.email')}：</strong>{selectedReservation.email}</p>
            <p><strong>{t('common.phone')}：</strong>{selectedReservation.phone}</p>
            <p><strong>{t('common.affiliation')}：</strong>{selectedReservation.affiliation}</p>
            <hr style={{ margin: '16px 0', border: 'none', borderTop: '1px solid #f0f0f0' }} />
            <p><strong>{t('admin.reservations.columns.visitDate')}：</strong>{dayjs(selectedReservation.visit_date).format('YYYY-MM-DD')}</p>
            <p><strong>{t('admin.reservations.columns.time')}：</strong>{selectedReservation.start_time} - {selectedReservation.end_time}</p>
            <p><strong>{t('admin.reservations.columns.location')}：</strong>{i18n.language === 'en' && selectedReservation.location_name_en ? selectedReservation.location_name_en : selectedReservation.location_name}</p>
            <p><strong>{t('admin.reservations.columns.visitorCount')}：</strong>{selectedReservation.visitor_count}</p>
            <p><strong>{t('admin.reservations.columns.purpose')}：</strong></p>
            <div style={{ padding: '12px', background: '#f5f5f5', borderRadius: '4px' }}>
              {selectedReservation.visit_purpose}
            </div>
            <hr style={{ margin: '16px 0', border: 'none', borderTop: '1px solid #f0f0f0' }} />
            <p><strong>{t('admin.reservations.columns.status')}：</strong>{getStatusTag(selectedReservation.status)}</p>
            <p><strong>{t('common.createTime')}：</strong>{dayjs(selectedReservation.created_at).format('YYYY-MM-DD HH:mm:ss')}</p>
            {selectedReservation.admin_comment && (
              <>
                <p><strong>{t('admin.reservations.modal.adminComment')}：</strong></p>
                <div style={{ padding: '12px', background: '#fff7e6', borderRadius: '4px' }}>
                  {selectedReservation.admin_comment}
                </div>
              </>
            )}
          </div>
        )}
      </Modal>

      {/* 批准模态框 */}
      <Modal
        title={t('admin.reservations.modal.approveTitle')}
        open={approveModalVisible}
        onOk={handleApprove}
        onCancel={() => {
          setApproveModalVisible(false)
          setAdminComment('')
        }}
        okText={t('common.confirm')}
        cancelText={t('common.cancel')}
      >
        <p style={{ marginBottom: '16px' }}>{t('admin.reservations.modal.approveConfirm')}</p>
        <TextArea
          rows={4}
          placeholder={t('admin.reservations.modal.adminCommentPlaceholder')}
          value={adminComment}
          onChange={(e) => setAdminComment(e.target.value)}
        />
      </Modal>

      {/* 拒绝模态框 */}
      <Modal
        title={t('admin.reservations.modal.denyTitle')}
        open={denyModalVisible}
        onOk={handleDeny}
        onCancel={() => {
          setDenyModalVisible(false)
          setAdminComment('')
        }}
        okText={t('common.confirm')}
        okButtonProps={{ danger: true }}
        cancelText={t('common.cancel')}
      >
        <p style={{ marginBottom: '16px', color: '#ff4d4f' }}>
          {t('admin.reservations.modal.denyConfirm')}
        </p>
        <TextArea
          rows={4}
          placeholder={t('admin.reservations.modal.denyReasonPlaceholder')}
          value={adminComment}
          onChange={(e) => setAdminComment(e.target.value)}
          required
        />
      </Modal>

      {/* 黑名单模态框 */}
      <Modal
        title={t('admin.reservations.modal.blacklistTitle')}
        open={blacklistModalVisible}
        onOk={handleAddToBlacklist}
        onCancel={() => {
          setBlacklistModalVisible(false)
          setBlacklistReason('')
          setBanUntil(null)
        }}
        okText={t('common.confirm')}
        okButtonProps={{ danger: true }}
        cancelText={t('common.cancel')}
        width={500}
      >
        {selectedReservation && (
          <>
            <p style={{ marginBottom: '16px', color: '#ff4d4f' }}>
              ⚠️ {t('admin.reservations.modal.blacklistConfirm', { username: selectedReservation.username })}
            </p>
            <p style={{ marginBottom: '8px', fontSize: '12px', color: '#666' }}>
              {t('admin.reservations.modal.blacklistWarning')}
            </p>
            <div style={{ marginBottom: '16px' }}>
              <label style={{ display: 'block', marginBottom: '8px' }}>{t('admin.reservations.modal.blacklistReason')}</label>
              <TextArea
                rows={4}
                placeholder={t('admin.reservations.modal.blacklistReasonPlaceholder')}
                value={blacklistReason}
                onChange={(e) => setBlacklistReason(e.target.value)}
                required
              />
            </div>
            <div>
              <label style={{ display: 'block', marginBottom: '8px' }}>
                {t('admin.reservations.modal.banUntil')}
              </label>
              <DatePicker
                showTime
                format="YYYY-MM-DD HH:mm:ss"
                placeholder={t('admin.reservations.modal.banUntilPlaceholder')}
                value={banUntil}
                onChange={setBanUntil}
                style={{ width: '100%' }}
                disabledDate={(current) => current && current < dayjs().startOf('day')}
              />
            </div>
          </>
        )}
      </Modal>
    </div>
  )
}

export default AdminReservations

