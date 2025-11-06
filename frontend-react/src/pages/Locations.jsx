import { useEffect, useState } from 'react'
import { Card, Row, Col, Tag, Button, Input, Select, Empty, Modal, Form, TimePicker, InputNumber, Switch, message } from 'antd'
import { EnvironmentOutlined, ClockCircleOutlined, TeamOutlined, PlusOutlined, EditOutlined } from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { locationsAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import dayjs from 'dayjs'
import './Locations.css'

const { Search } = Input
const { Option } = Select
const { TextArea } = Input

function Locations() {
  const [loading, setLoading] = useState(false)
  const [locations, setLocations] = useState([])
  const [filteredLocations, setFilteredLocations] = useState([])
  const [categoryFilter, setCategoryFilter] = useState('all')
  const [searchText, setSearchText] = useState('')
  const [editModalVisible, setEditModalVisible] = useState(false)
  const [editingLocation, setEditingLocation] = useState(null)
  const [form] = Form.useForm()
  const navigate = useNavigate()
  const { user } = useAuthStore()
  const isAdmin = user?.role === 'admin'
  const isStaff = user?.role === 'staff'
  const isVisitor = user?.role === 'visitor'

  useEffect(() => {
    fetchLocations()
  }, [])

  useEffect(() => {
    filterLocations()
  }, [locations, categoryFilter, searchText])

  const fetchLocations = async () => {
    setLoading(true)
    try {
      const response = await locationsAPI.getLocations()
      setLocations(response.data || [])
    } catch (error) {
      console.error('Failed to fetch locations:', error)
    } finally {
      setLoading(false)
    }
  }

  const filterLocations = () => {
    let filtered = [...locations]

    // 按类别过滤
    if (categoryFilter !== 'all') {
      filtered = filtered.filter(loc => loc.category === categoryFilter)
    }

    // 按搜索文本过滤
    if (searchText) {
      filtered = filtered.filter(loc =>
        loc.location_name.toLowerCase().includes(searchText.toLowerCase()) ||
        loc.description?.toLowerCase().includes(searchText.toLowerCase())
      )
    }

    // 排序：可用的地点排在前面，不可用的排在后面
    filtered.sort((a, b) => {
      if (a.is_available === b.is_available) return 0
      return a.is_available ? -1 : 1
    })

    setFilteredLocations(filtered)
  }

  const categories = [...new Set(locations.map(loc => loc.category))]

  const getStatusTag = (isAvailable) => {
    return isAvailable ? (
      <Tag color="green">可用</Tag>
    ) : (
      <Tag color="red">不可用</Tag>
    )
  }

  const handleReserve = (locationId) => {
    navigate('/dashboard/reservations/create', { state: { locationId } })
  }

  const handleEdit = (location) => {
    setEditingLocation(location)
    form.setFieldsValue({
      location_name: location.location_name,
      building: location.building,
      floor: location.floor,
      capacity: location.capacity,
      description: location.description,
      category: location.category,
      opening_time: location.opening_time ? dayjs(location.opening_time, 'HH:mm:ss') : null,
      closing_time: location.closing_time ? dayjs(location.closing_time, 'HH:mm:ss') : null,
      is_available: location.is_available,
    })
    setEditModalVisible(true)
  }

  const handleEditSubmit = async () => {
    try {
      const values = await form.validateFields()
      
      // 格式化时间
      const updateData = {
        ...values,
        opening_time: values.opening_time ? values.opening_time.format('HH:mm:ss') : null,
        closing_time: values.closing_time ? values.closing_time.format('HH:mm:ss') : null,
      }

      await locationsAPI.updateLocation(editingLocation.location_id, updateData)
      message.success('地点信息更新成功')
      setEditModalVisible(false)
      form.resetFields()
      setEditingLocation(null)
      fetchLocations() // 刷新列表
    } catch (error) {
      if (error.errorFields) {
        message.error('请填写所有必填字段')
      } else {
        message.error(error.message || '更新失败')
      }
    }
  }

  const handleEditCancel = () => {
    setEditModalVisible(false)
    form.resetFields()
    setEditingLocation(null)
  }

  return (
    <div className="locations-page slide-up">
      <div className="locations-container">
        {/* 固定的搜索区域 */}
        <div className="locations-filters">
          <Card className="custom-card">
            <Search
              placeholder="搜索地点名称或描述..."
              size="large"
              value={searchText}
              onChange={(e) => setSearchText(e.target.value)}
              allowClear
            />
          </Card>
        </div>

        {/* 可滚动的地点列表区域 */}
        <div className="locations-content">
          {filteredLocations.length === 0 ? (
            <Card className="custom-card">
              <Empty description="没有找到匹配的地点" />
            </Card>
          ) : (
            <Row gutter={[16, 16]}>
              {filteredLocations.map(location => (
            <Col xs={24} sm={12} lg={8} key={location.location_id}>
              <Card
                className="location-card custom-card"
                hoverable
                cover={
                  <div className="location-image" style={{
                    backgroundImage: `url(/${location.location_name}.jpeg), url(/${location.location_name}.jpg)`,
                    backgroundSize: 'cover',
                    backgroundPosition: 'center',
                    height: '200px',
                    backgroundColor: '#f0f0f0'
                  }}>
                  </div>
                }
                actions={
                  isAdmin 
                    ? [
                        <Button
                          type="link"
                          icon={<EditOutlined />}
                          onClick={() => handleEdit(location)}
                        >
                          编辑地点
                        </Button>
                      ]
                    : isVisitor && location.is_available
                    ? [
                        <Button
                          type="link"
                          icon={<PlusOutlined />}
                          onClick={() => handleReserve(location.location_id)}
                        >
                          预约此地点
                        </Button>
                      ]
                    : []
                }
              >
                <Card.Meta
                  title={
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                      <span>
                        <EnvironmentOutlined style={{ marginRight: '8px' }} />
                        {location.location_name}
                      </span>
                      {getStatusTag(location.is_available)}
                    </div>
                  }
                  description={
                    <div className="location-details">
                      <div className="location-info">
                        <ClockCircleOutlined /> 公休日 09:00-18:00
                      </div>
                      <div className="location-info">
                        <TeamOutlined /> 容量: {location.capacity} 人
                      </div>
                    </div>
                  }
                />
              </Card>
            </Col>
              ))}
            </Row>
          )}
        </div>
      </div>

      {/* 编辑地点模态框 */}
      <Modal
        title="编辑地点信息"
        open={editModalVisible}
        onOk={handleEditSubmit}
        onCancel={handleEditCancel}
        width={600}
        okText="保存"
        cancelText="取消"
      >
        <Form
          form={form}
          layout="vertical"
        >
          <Form.Item
            name="location_name"
            label="地点名称"
            rules={[{ required: true, message: '请输入地点名称' }]}
          >
            <Input placeholder="请输入地点名称" />
          </Form.Item>

          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="building"
                label="建筑"
                rules={[{ required: true, message: '请输入建筑名称' }]}
              >
                <Input placeholder="如：道远楼" />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="floor"
                label="楼层"
              >
                <Input placeholder="如：3F" />
              </Form.Item>
            </Col>
          </Row>

          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="capacity"
                label="容量"
                rules={[{ required: true, message: '请输入容量' }]}
              >
                <InputNumber min={1} style={{ width: '100%' }} placeholder="可容纳人数" />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="category"
                label="类别"
                rules={[{ required: true, message: '请输入类别' }]}
              >
                <Input placeholder="如：会议室" />
              </Form.Item>
            </Col>
          </Row>

          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="opening_time"
                label="开放时间"
              >
                <TimePicker format="HH:mm" style={{ width: '100%' }} placeholder="选择开放时间" />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="closing_time"
                label="关闭时间"
              >
                <TimePicker format="HH:mm" style={{ width: '100%' }} placeholder="选择关闭时间" />
              </Form.Item>
            </Col>
          </Row>

          <Form.Item
            name="description"
            label="描述"
          >
            <TextArea rows={3} placeholder="请输入地点描述" />
          </Form.Item>

          <Form.Item
            name="is_available"
            label="是否可用"
            valuePropName="checked"
          >
            <Switch checkedChildren="可用" unCheckedChildren="不可用" />
          </Form.Item>
        </Form>
      </Modal>
    </div>
  )
}

export default Locations

