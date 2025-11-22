import { useEffect, useState } from 'react'
import { Card, Row, Col, Tag, Button, Input, Select, Empty, Modal, Form, TimePicker, InputNumber, Switch, message } from 'antd'
import { EnvironmentOutlined, ClockCircleOutlined, TeamOutlined, PlusOutlined, EditOutlined } from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { locationsAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import { useTranslation } from 'react-i18next'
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
  const { t, i18n } = useTranslation()
  const isAdmin = user?.role === 'admin'
  const isStaff = user?.role === 'staff'
  const isVisitor = user?.role === 'visitor'

  // 根据当前语言获取地点名称
  const getLocationName = (location) => {
    return i18n.language === 'en' && location.location_name_en 
      ? location.location_name_en 
      : location.location_name
  }

  // 根据当前语言获取建筑名称
  const getBuildingName = (location) => {
    return i18n.language === 'en' && location.building_en 
      ? location.building_en 
      : location.building
  }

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

    // 按搜索文本过滤（支持中英文搜索）
    if (searchText) {
      const searchLower = searchText.toLowerCase()
      filtered = filtered.filter(loc =>
        loc.location_name.toLowerCase().includes(searchLower) ||
        loc.location_name_en?.toLowerCase().includes(searchLower) ||
        loc.building.toLowerCase().includes(searchLower) ||
        loc.building_en?.toLowerCase().includes(searchLower) ||
        loc.description?.toLowerCase().includes(searchLower) ||
        loc.description_en?.toLowerCase().includes(searchLower)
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
      <Tag color="green">{t('locations.available')}</Tag>
    ) : (
      <Tag color="red">{t('locations.unavailable')}</Tag>
    )
  }

  const handleReserve = (locationId) => {
    navigate('/dashboard/reservations/create', { state: { locationId } })
  }

  const handleEdit = (location) => {
    setEditingLocation(location)
    const isEnglish = i18n.language === 'en'
    form.setFieldsValue({
      location_name: isEnglish && location.location_name_en ? location.location_name_en : location.location_name,
      building: isEnglish && location.building_en ? location.building_en : location.building,
      floor: location.floor,
      capacity: location.capacity,
      description: isEnglish && location.description_en ? location.description_en : location.description,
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
      
      // 移除不可编辑的字段（地点名称和建筑）
      const { location_name, building, ...editableFields } = values
      
      // 格式化时间
      const updateData = {
        ...editableFields,
        opening_time: editableFields.opening_time ? editableFields.opening_time.format('HH:mm:ss') : null,
        closing_time: editableFields.closing_time ? editableFields.closing_time.format('HH:mm:ss') : null,
      }

      await locationsAPI.updateLocation(editingLocation.location_id, updateData)
      message.success(t('locations.updateSuccess'))
      setEditModalVisible(false)
      form.resetFields()
      setEditingLocation(null)
      fetchLocations() // 刷新列表
    } catch (error) {
      if (error.errorFields) {
        message.error(t('locations.fillAllFields'))
      } else {
        message.error(error.message || t('locations.updateFailed'))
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
              placeholder={t('locations.searchPlaceholder')}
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
                          {t('locations.editLocation')}
                        </Button>
                      ]
                    : isVisitor && location.is_available
                    ? [
                        <Button
                          type="link"
                          icon={<PlusOutlined />}
                        onClick={() => handleReserve(location.location_id)}
                      >
                        {t('locations.makeReservation')}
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
                        {getLocationName(location)}
                      </span>
                      {getStatusTag(location.is_available)}
                    </div>
                  }
                  description={
                    <div className="location-details">
                      <div className="location-info">
                        <ClockCircleOutlined /> {t('locations.publicHolidays')} 09:00-18:00
                      </div>
                      <div className="location-info">
                        <TeamOutlined /> {t('locations.capacity')}: {location.capacity} {t('locations.people')}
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
        title={t('locations.editLocationInfo')}
        open={editModalVisible}
        onOk={handleEditSubmit}
        onCancel={handleEditCancel}
        width={600}
        okText={t('common.save')}
        cancelText={t('common.cancel')}
      >
        <Form
          form={form}
          layout="vertical"
        >
          <Form.Item
            name="location_name"
            label={t('locations.form.locationName')}
          >
            <Input disabled placeholder={t('locations.form.enterLocationName')} />
          </Form.Item>

          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="building"
                label={t('locations.form.building')}
              >
                <Input disabled placeholder={t('locations.form.buildingPlaceholder')} />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="floor"
                label={t('locations.form.floor')}
              >
                <Input placeholder={t('locations.form.floorPlaceholder')} />
              </Form.Item>
            </Col>
          </Row>

          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="capacity"
                label={t('locations.form.capacity')}
                rules={[{ required: true, message: t('locations.form.enterCapacity') }]}
              >
                <InputNumber min={1} style={{ width: '100%' }} placeholder={t('locations.form.capacityPlaceholder')} />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="category"
                label={t('locations.form.category')}
              >
                <Input placeholder={t('locations.form.categoryPlaceholder')} />
              </Form.Item>
            </Col>
          </Row>

          <Row gutter={16}>
            <Col span={12}>
              <Form.Item
                name="opening_time"
                label={t('locations.form.openingTime')}
              >
                <TimePicker format="HH:mm" style={{ width: '100%' }} placeholder={t('locations.form.selectOpeningTime')} />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="closing_time"
                label={t('locations.form.closingTime')}
              >
                <TimePicker format="HH:mm" style={{ width: '100%' }} placeholder={t('locations.form.selectClosingTime')} />
              </Form.Item>
            </Col>
          </Row>

          <Form.Item
            name="description"
            label={t('locations.form.description')}
          >
            <TextArea rows={3} placeholder={t('locations.form.descriptionPlaceholder')} />
          </Form.Item>

          <Form.Item
            name="is_available"
            label={t('locations.form.isAvailable')}
            valuePropName="checked"
          >
            <Switch checkedChildren={t('locations.available')} unCheckedChildren={t('locations.unavailable')} />
          </Form.Item>
        </Form>
      </Modal>
    </div>
  )
}

export default Locations

