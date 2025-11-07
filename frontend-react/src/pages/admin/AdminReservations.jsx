import { useEffect, useState } from 'react'
import { Card, Table, Tag, Button, Space, Modal, Input, message, Select, DatePicker } from 'antd'
import { CheckOutlined, CloseOutlined, EyeOutlined, FilterOutlined, UserDeleteOutlined } from '@ant-design/icons'
import { useLocation, useNavigate } from 'react-router-dom'
import { adminAPI, blacklistAPI } from '../../services/api'
import dayjs from 'dayjs'
import './AdminReservations.css'

const { TextArea } = Input
const { Option } = Select
const { RangePicker } = DatePicker

function AdminReservations() {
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
      message.error('获取预约列表失败: ' + (error.response?.data?.message || error.message))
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
      message.success('预约已批准')
      setApproveModalVisible(false)
      setAdminComment('')
      fetchReservations()
    } catch (error) {
      message.error('批准失败')
    }
  }

  const handleDeny = async () => {
    if (!selectedReservation || !adminComment.trim()) {
      message.warning('请填写拒绝原因')
      return
    }
    try {
      await adminAPI.denyReservation(selectedReservation.reservation_id, {
        admin_comment: adminComment
      })
      message.success('预约已拒绝')
      setDenyModalVisible(false)
      setAdminComment('')
      fetchReservations()
    } catch (error) {
      message.error('拒绝失败')
    }
  }

  const handleAddToBlacklist = async () => {
    if (!selectedReservation) return
    if (!blacklistReason.trim()) {
      message.warning('请填写封禁原因')
      return
    }
    try {
      await blacklistAPI.addToBlacklist({
        user_id: selectedReservation.visitor_id,
        reason: blacklistReason,
        ban_until: banUntil ? banUntil.toISOString() : null,
      })
      message.success('已添加到黑名单')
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
      width: 70,
    },
    {
      title: '申请人',
      dataIndex: 'username',
      key: 'username',
    },
    {
      title: '联系方式',
      dataIndex: 'phone',
      key: 'phone',
    },
    {
      title: '访问日期',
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
      title: '人数',
      dataIndex: 'visitor_count',
      key: 'visitor_count',
      width: 70,
    },
    {
      title: '状态',
      dataIndex: 'status',
      key: 'status',
      render: (status) => getStatusTag(status),
    },
    {
      title: '申请时间',
      dataIndex: 'created_at',
      key: 'created_at',
      render: (date) => dayjs(date).format('MM-DD HH:mm'),
    },
    {
      title: '操作',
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
            详情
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
                批准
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
                拒绝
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
        title="预约详情"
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
              加入黑名单
            </Button>
            <Button onClick={() => setDetailModalVisible(false)}>
              关闭
            </Button>
          </Space>
        }
        width={600}
      >
        {selectedReservation && (
          <div style={{ lineHeight: '2.2' }}>
            <p><strong>预约ID：</strong>{selectedReservation.reservation_id}</p>
            <p><strong>申请人：</strong>{selectedReservation.username}</p>
            <p><strong>邮箱：</strong>{selectedReservation.email}</p>
            <p><strong>电话：</strong>{selectedReservation.phone}</p>
            <p><strong>所属单位：</strong>{selectedReservation.affiliation}</p>
            <hr style={{ margin: '16px 0', border: 'none', borderTop: '1px solid #f0f0f0' }} />
            <p><strong>访问日期：</strong>{dayjs(selectedReservation.visit_date).format('YYYY-MM-DD')}</p>
            <p><strong>时间段：</strong>{selectedReservation.start_time} - {selectedReservation.end_time}</p>
            <p><strong>地点：</strong>{selectedReservation.location_name}</p>
            <p><strong>访客人数：</strong>{selectedReservation.visitor_count}</p>
            <p><strong>访问目的：</strong></p>
            <div style={{ padding: '12px', background: '#f5f5f5', borderRadius: '4px' }}>
              {selectedReservation.visit_purpose}
            </div>
            <hr style={{ margin: '16px 0', border: 'none', borderTop: '1px solid #f0f0f0' }} />
            <p><strong>状态：</strong>{getStatusTag(selectedReservation.status)}</p>
            <p><strong>申请时间：</strong>{dayjs(selectedReservation.created_at).format('YYYY-MM-DD HH:mm:ss')}</p>
            {selectedReservation.admin_comment && (
              <>
                <p><strong>管理员备注：</strong></p>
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
        title="批准预约"
        open={approveModalVisible}
        onOk={handleApprove}
        onCancel={() => {
          setApproveModalVisible(false)
          setAdminComment('')
        }}
        okText="确认批准"
        cancelText="取消"
      >
        <p style={{ marginBottom: '16px' }}>确认批准此预约申请？</p>
        <TextArea
          rows={4}
          placeholder="备注信息（选填）"
          value={adminComment}
          onChange={(e) => setAdminComment(e.target.value)}
        />
      </Modal>

      {/* 拒绝模态框 */}
      <Modal
        title="拒绝预约"
        open={denyModalVisible}
        onOk={handleDeny}
        onCancel={() => {
          setDenyModalVisible(false)
          setAdminComment('')
        }}
        okText="确认拒绝"
        okButtonProps={{ danger: true }}
        cancelText="取消"
      >
        <p style={{ marginBottom: '16px', color: '#ff4d4f' }}>
          确认拒绝此预约申请？请务必填写拒绝原因。
        </p>
        <TextArea
          rows={4}
          placeholder="请输入拒绝原因（必填）"
          value={adminComment}
          onChange={(e) => setAdminComment(e.target.value)}
          required
        />
      </Modal>

      {/* 黑名单模态框 */}
      <Modal
        title="添加到黑名单"
        open={blacklistModalVisible}
        onOk={handleAddToBlacklist}
        onCancel={() => {
          setBlacklistModalVisible(false)
          setBlacklistReason('')
          setBanUntil(null)
        }}
        okText="确认添加"
        okButtonProps={{ danger: true }}
        cancelText="取消"
        width={500}
      >
        {selectedReservation && (
          <>
            <p style={{ marginBottom: '16px', color: '#ff4d4f' }}>
              ⚠️ 确认将用户 <strong>{selectedReservation.username}</strong> 添加到黑名单？
            </p>
            <p style={{ marginBottom: '8px', fontSize: '12px', color: '#666' }}>
              黑名单用户将无法创建新预约
            </p>
            <div style={{ marginBottom: '16px' }}>
              <label style={{ display: 'block', marginBottom: '8px' }}>封禁原因（必填）</label>
              <TextArea
                rows={4}
                placeholder="请输入封禁原因，如：多次预约未到场、违反规定等"
                value={blacklistReason}
                onChange={(e) => setBlacklistReason(e.target.value)}
                required
              />
            </div>
            <div>
              <label style={{ display: 'block', marginBottom: '8px' }}>
                解禁时间（可选，不设置则永久封禁）
              </label>
              <DatePicker
                showTime
                format="YYYY-MM-DD HH:mm:ss"
                placeholder="选择解禁时间"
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

