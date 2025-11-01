import { useEffect, useState } from 'react'
import { Card, Table, Button, Modal, Form, Input, DatePicker, Switch, message, Tag, Space, Popconfirm } from 'antd'
import { UserDeleteOutlined, PlusOutlined, EditOutlined, DeleteOutlined, CheckCircleOutlined, CloseCircleOutlined } from '@ant-design/icons'
import { blacklistAPI } from '../../services/api'
import dayjs from 'dayjs'

function AdminBlacklist() {
  const [loading, setLoading] = useState(false)
  const [blacklist, setBlacklist] = useState([])
  const [modalVisible, setModalVisible] = useState(false)
  const [editingItem, setEditingItem] = useState(null)
  const [form] = Form.useForm()
  const [pagination, setPagination] = useState({
    current: 1,
    pageSize: 10,
    total: 0,
  })

  useEffect(() => {
    fetchBlacklist()
  }, [pagination.current])

  const fetchBlacklist = async () => {
    setLoading(true)
    try {
      const response = await blacklistAPI.getBlacklist({
        page: pagination.current,
        limit: pagination.pageSize,
      })
      
      const data = response.data?.items || []
      const total = response.data?.total || 0
      
      setBlacklist(data)
      setPagination(prev => ({ ...prev, total }))
    } catch (error) {
      message.error('获取黑名单列表失败')
    } finally {
      setLoading(false)
    }
  }

  const handleAdd = () => {
    setEditingItem(null)
    form.resetFields()
    setModalVisible(true)
  }

  const handleEdit = (record) => {
    setEditingItem(record)
    form.setFieldsValue({
      reason: record.reason,
      ban_until: record.ban_until ? dayjs(record.ban_until) : null,
      is_active: record.is_active,
    })
    setModalVisible(true)
  }

  const handleDelete = async (id) => {
    try {
      await blacklistAPI.removeFromBlacklist(id)
      message.success('已移除黑名单')
      fetchBlacklist()
    } catch (error) {
      message.error('移除失败')
    }
  }

  const handleSubmit = async () => {
    try {
      const values = await form.validateFields()
      
      const data = {
        ...values,
        ban_until: values.ban_until ? values.ban_until.toISOString() : null,
      }

      if (editingItem) {
        // 更新
        await blacklistAPI.updateBlacklist(editingItem.blacklist_id, data)
        message.success('更新成功')
      } else {
        // 新增 - 需要user_id
        message.error('请使用预约管理页面添加用户到黑名单')
        setModalVisible(false)
        return
      }

      setModalVisible(false)
      fetchBlacklist()
    } catch (error) {
      if (error.errorFields) {
        // 表单验证错误
        return
      }
      message.error(editingItem ? '更新失败' : '添加失败')
    }
  }

  const getStatusTag = (item) => {
    if (!item.is_active) {
      return <Tag color="default">已解除</Tag>
    }
    
    if (item.ban_until) {
      const isExpired = dayjs(item.ban_until).isBefore(dayjs())
      if (isExpired) {
        return <Tag color="orange">已过期</Tag>
      }
      return <Tag color="red">临时封禁</Tag>
    }
    
    return <Tag color="volcano">永久封禁</Tag>
  }

  const columns = [
    {
      title: '用户名',
      dataIndex: ['user', 'username'],
      key: 'username',
      render: (text) => text || '-',
    },
    {
      title: '邮箱',
      dataIndex: ['user', 'email'],
      key: 'email',
      render: (text) => text || '-',
    },
    {
      title: '手机',
      dataIndex: ['user', 'phone'],
      key: 'phone',
      render: (text) => text || '-',
    },
    {
      title: '单位',
      dataIndex: ['user', 'affiliation'],
      key: 'affiliation',
      render: (text) => text || '-',
    },
    {
      title: '封禁原因',
      dataIndex: 'reason',
      key: 'reason',
      ellipsis: true,
    },
    {
      title: '状态',
      key: 'status',
      render: (_, record) => getStatusTag(record),
    },
    {
      title: '封禁时间',
      dataIndex: 'banned_at',
      key: 'banned_at',
      render: (date) => date ? dayjs(date).format('YYYY-MM-DD HH:mm') : '-',
    },
    {
      title: '解禁时间',
      dataIndex: 'ban_until',
      key: 'ban_until',
      render: (date) => date ? dayjs(date).format('YYYY-MM-DD HH:mm') : '永久',
    },
    {
      title: '操作人',
      dataIndex: ['banned_by_user', 'username'],
      key: 'banned_by',
      render: (text) => text || '-',
    },
    {
      title: '操作',
      key: 'action',
      fixed: 'right',
      width: 180,
      render: (_, record) => (
        <Space>
          <Button
            type="link"
            size="small"
            icon={<EditOutlined />}
            onClick={() => handleEdit(record)}
          >
            编辑
          </Button>
          <Popconfirm
            title="确定要移除此用户吗？"
            description="移除后用户可以正常使用系统"
            onConfirm={() => handleDelete(record.blacklist_id)}
            okText="确定"
            cancelText="取消"
          >
            <Button
              type="link"
              danger
              size="small"
              icon={<DeleteOutlined />}
              disabled={!record.is_active}
            >
              移除
            </Button>
          </Popconfirm>
        </Space>
      ),
    },
  ]

  return (
    <div className="slide-up">
      <Card
        title={
          <Space>
            <UserDeleteOutlined />
            <span>黑名单管理</span>
          </Space>
        }
        extra={
          <Button
            type="primary"
            icon={<PlusOutlined />}
            onClick={handleAdd}
          >
            添加黑名单
          </Button>
        }
      >
        <Table
          columns={columns}
          dataSource={blacklist}
          rowKey="blacklist_id"
          loading={loading}
          pagination={{
            ...pagination,
            showSizeChanger: true,
            showTotal: (total) => `共 ${total} 条记录`,
            onChange: (page, pageSize) => {
              setPagination({ ...pagination, current: page, pageSize })
            },
          }}
          scroll={{ x: 1200 }}
        />
      </Card>

      <Modal
        title={editingItem ? '编辑黑名单' : '添加黑名单'}
        open={modalVisible}
        onOk={handleSubmit}
        onCancel={() => setModalVisible(false)}
        okText="保存"
        cancelText="取消"
        width={600}
      >
        {!editingItem && (
          <div style={{ 
            padding: '12px', 
            background: '#fff7e6', 
            border: '1px solid #ffd591',
            borderRadius: '4px',
            marginBottom: '16px'
          }}>
            <p style={{ margin: 0 }}>
              💡 提示：要添加用户到黑名单，请前往<strong>预约管理</strong>页面，
              在具体预约记录中选择"加入黑名单"操作。
            </p>
          </div>
        )}
        
        <Form
          form={form}
          layout="vertical"
          initialValues={{
            is_active: true,
          }}
        >
          <Form.Item
            name="reason"
            label="封禁原因"
            rules={[{ required: true, message: '请输入封禁原因' }]}
          >
            <Input.TextArea
              rows={4}
              placeholder="请输入封禁原因，如：多次预约未到场、违反规定等"
            />
          </Form.Item>

          <Form.Item
            name="ban_until"
            label="解禁时间"
            tooltip="不设置则为永久封禁"
          >
            <DatePicker
              showTime
              format="YYYY-MM-DD HH:mm:ss"
              placeholder="选择解禁时间（可选）"
              style={{ width: '100%' }}
              disabledDate={(current) => current && current < dayjs().startOf('day')}
            />
          </Form.Item>

          {editingItem && (
            <Form.Item
              name="is_active"
              label="封禁状态"
              valuePropName="checked"
            >
              <Switch
                checkedChildren={<CheckCircleOutlined />}
                unCheckedChildren={<CloseCircleOutlined />}
                checkedChildren="生效中"
                unCheckedChildren="已解除"
              />
            </Form.Item>
          )}
        </Form>
      </Modal>
    </div>
  )
}

export default AdminBlacklist

