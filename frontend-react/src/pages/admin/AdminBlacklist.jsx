import { useEffect, useState } from 'react'
import { Card, Table, Button, Modal, Form, Input, DatePicker, Switch, message, Tag, Space, Popconfirm } from 'antd'
import { UserDeleteOutlined, PlusOutlined, EditOutlined, DeleteOutlined, CheckCircleOutlined, CloseCircleOutlined } from '@ant-design/icons'
import { blacklistAPI } from '../../services/api'
import { useTranslation } from 'react-i18next'
import dayjs from 'dayjs'

function AdminBlacklist() {
  const { t } = useTranslation()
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
      message.error(t('admin.blacklist.fetchFailed'))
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
      message.success(t('admin.blacklist.removeSuccess'))
      fetchBlacklist()
    } catch (error) {
      message.error(t('admin.blacklist.removeFailed'))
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
        message.success(t('admin.blacklist.updateSuccess'))
      } else {
        // 新增 - 需要user_id
        message.error(t('admin.blacklist.addFromReservation'))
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
      message.error(t('admin.blacklist.updateFailed'))
    }
  }

  const getStatusTag = (item) => {
    if (!item.is_active) {
      return <Tag color="default">{t('admin.blacklist.status.expired')}</Tag>
    }
    
    if (item.ban_until) {
      const isExpired = dayjs(item.ban_until).isBefore(dayjs())
      if (isExpired) {
        return <Tag color="orange">{t('admin.blacklist.status.expired')}</Tag>
      }
      return <Tag color="red">{t('admin.blacklist.status.active')}</Tag>
    }
    
    return <Tag color="volcano">{t('admin.blacklist.status.permanent')}</Tag>
  }

  const columns = [
    {
      title: t('admin.blacklist.columns.username'),
      dataIndex: ['user', 'username'],
      key: 'username',
      render: (text) => text || '-',
    },
    {
      title: t('admin.blacklist.columns.email'),
      dataIndex: ['user', 'email'],
      key: 'email',
      render: (text) => text || '-',
    },
    {
      title: t('admin.blacklist.columns.phone'),
      dataIndex: ['user', 'phone'],
      key: 'phone',
      render: (text) => text || '-',
    },
    {
      title: t('common.affiliation'),
      dataIndex: ['user', 'affiliation'],
      key: 'affiliation',
      render: (text) => text || '-',
    },
    {
      title: t('admin.blacklist.columns.reason'),
      dataIndex: 'reason',
      key: 'reason',
      ellipsis: true,
    },
    {
      title: t('admin.blacklist.columns.status'),
      key: 'status',
      render: (_, record) => getStatusTag(record),
    },
    {
      title: t('admin.blacklist.columns.createdAt'),
      dataIndex: 'banned_at',
      key: 'banned_at',
      render: (date) => date ? dayjs(date).format('YYYY-MM-DD HH:mm') : '-',
    },
    {
      title: t('admin.blacklist.columns.banUntil'),
      dataIndex: 'ban_until',
      key: 'ban_until',
      render: (date) => date ? dayjs(date).format('YYYY-MM-DD HH:mm') : t('admin.blacklist.status.permanent'),
    },
    {
      title: t('common.createdBy'),
      dataIndex: ['banned_by_user', 'username'],
      key: 'banned_by',
      render: (text) => text || '-',
    },
    {
      title: t('admin.blacklist.columns.actions'),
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
            {t('admin.blacklist.actions.edit')}
          </Button>
          <Popconfirm
            title={t('admin.blacklist.confirmRemove')}
            onConfirm={() => handleDelete(record.blacklist_id)}
            okText={t('common.confirm')}
            cancelText={t('common.cancel')}
          >
            <Button
              type="link"
              danger
              size="small"
              icon={<DeleteOutlined />}
              disabled={!record.is_active}
            >
              {t('admin.blacklist.actions.remove')}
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
            <span>{t('admin.blacklist.title')}</span>
          </Space>
        }
        extra={
          <Button
            type="primary"
            icon={<PlusOutlined />}
            onClick={handleAdd}
          >
            {t('admin.blacklist.actions.add')}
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
            showTotal: (total) => `${t('common.total')} ${total} ${t('common.records')}`,
            onChange: (page, pageSize) => {
              setPagination({ ...pagination, current: page, pageSize })
            },
          }}
          scroll={{ x: 1200 }}
        />
      </Card>

      <Modal
        title={editingItem ? t('admin.blacklist.modal.editTitle') : t('admin.blacklist.actions.add')}
        open={modalVisible}
        onOk={handleSubmit}
        onCancel={() => setModalVisible(false)}
        okText={t('common.save')}
        cancelText={t('common.cancel')}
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
              💡 {t('admin.blacklist.addFromReservation')}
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
            label={t('admin.blacklist.modal.reason')}
            rules={[{ required: true, message: t('admin.blacklist.modal.reasonPlaceholder') }]}
          >
            <Input.TextArea
              rows={4}
              placeholder={t('admin.blacklist.modal.reasonPlaceholder')}
            />
          </Form.Item>

          <Form.Item
            name="ban_until"
            label={t('admin.blacklist.modal.banUntil')}
          >
            <DatePicker
              showTime
              format="YYYY-MM-DD HH:mm:ss"
              placeholder={t('admin.blacklist.modal.banUntilPlaceholder')}
              style={{ width: '100%' }}
              disabledDate={(current) => current && current < dayjs().startOf('day')}
            />
          </Form.Item>

          {editingItem && (
            <Form.Item
              name="is_active"
              label={t('admin.blacklist.modal.isActive')}
              valuePropName="checked"
            >
              <Switch
                checkedChildren={t('admin.blacklist.status.active')}
                unCheckedChildren={t('admin.blacklist.status.expired')}
              />
            </Form.Item>
          )}
        </Form>
      </Modal>
    </div>
  )
}

export default AdminBlacklist

