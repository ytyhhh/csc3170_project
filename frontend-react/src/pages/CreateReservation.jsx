import { useState, useEffect } from 'react'
import { Card, Form, Select, DatePicker, TimePicker, InputNumber, Input, Button, message, Row, Col, Space } from 'antd'
import { CalendarOutlined } from '@ant-design/icons'
import { useNavigate, useLocation } from 'react-router-dom'
import { reservationsAPI, locationsAPI } from '../services/api'
import dayjs from 'dayjs'

const { Option } = Select
const { TextArea } = Input

function CreateReservation() {
  const [form] = Form.useForm()
  const [loading, setLoading] = useState(false)
  const [locations, setLocations] = useState([])
  const [selectedLocation, setSelectedLocation] = useState(null)
  const navigate = useNavigate()
  const location = useLocation()
  const preselectedLocationId = location.state?.locationId

  useEffect(() => {
    fetchLocations()
  }, [])

  // 当地点列表加载完成且有预选地点时，自动选中
  useEffect(() => {
    if (preselectedLocationId && locations.length > 0) {
      const location = locations.find(l => l.location_id === preselectedLocationId)
      if (location) {
        form.setFieldsValue({ location_id: preselectedLocationId })
        setSelectedLocation(location)
      }
    }
  }, [locations, preselectedLocationId, form])

  const fetchLocations = async () => {
    try {
      const response = await locationsAPI.getLocations({ status: 'available' })
      setLocations(response.data || [])
    } catch (error) {
      message.error('获取地点列表失败')
    }
  }

  const handleLocationChange = (locationId) => {
    const location = locations.find(l => l.location_id === locationId)
    setSelectedLocation(location)
  }

  const handleSubmit = async (values) => {
    setLoading(true)
    try {
      const data = {
        location_id: values.location_id,
        visit_date: values.visit_date.format('YYYY-MM-DD'),
        visit_time_start: values.start_time.format('HH:mm:ss'),
        visit_time_end: values.end_time.format('HH:mm:ss'),
        purpose: values.visit_purpose,
        visitor_count: values.visitor_count || 1,
      }

      await reservationsAPI.createReservation(data)
      message.success('预约创建成功！')
      navigate('/dashboard/reservations')
    } catch (error) {
      message.error(error.message || '创建预约失败')
    } finally {
      setLoading(false)
    }
  }

  const disabledDate = (current) => {
    // 不能选择过去的日期
    if (current && current < dayjs().startOf('day')) {
      return true
    }
    // 只能选择周末（周六或周日）
    const day = current.day()
    return day !== 0 && day !== 6  // 0=周日, 6=周六
  }

  const disabledTime = () => {
    return {
      disabledHours: () => {
        // 只允许 9:00 - 18:00，所以禁用 0-8 和 19-23
        return [...Array(9).keys()].concat([...Array(6).keys()].map(i => i + 19))
      }
    }
  }

  return (
    <div className="slide-up page-container">
      <Card
        title={
          <span>
            <CalendarOutlined style={{ marginRight: '8px' }} />
            创建新预约
          </span>
        }
        className="custom-card"
        style={{ maxWidth: '800px', margin: '0 auto' }}
      >
        <div style={{
          padding: '12px',
          background: '#e6f7ff',
          border: '1px solid #91d5ff',
          borderRadius: '8px',
          marginBottom: '24px'
        }}>
          <p style={{ margin: 0, color: '#0050b3' }}>
            <strong>📌 预约须知：</strong>仅开放公休日（周六、周日）预约，开放时间为 09:00-18:00
          </p>
        </div>
        
        <Form
          form={form}
          layout="vertical"
          onFinish={handleSubmit}
          initialValues={{
            visitor_count: 1,
          }}
        >
          <Form.Item
            name="location_id"
            label="访问地点"
            rules={[{ required: true, message: '请选择访问地点' }]}
          >
            <Select
              placeholder="请选择地点"
              size="large"
              onChange={handleLocationChange}
              showSearch
              filterOption={(input, option) =>
                option.children.toLowerCase().includes(input.toLowerCase())
              }
            >
              {locations.map(location => (
                <Option key={location.location_id} value={location.location_id}>
                  {location.location_name}
                </Option>
              ))}
            </Select>
          </Form.Item>

          {selectedLocation && (
            <div style={{
              padding: '12px',
              background: '#f5f5f5',
              borderRadius: '8px',
              marginBottom: '24px'
            }}>
              <Row gutter={[16, 8]}>
                <Col xs={24} sm={12}>
                  <p><strong>建筑：</strong>{selectedLocation.building}</p>
                  <p><strong>容量：</strong>{selectedLocation.capacity} 人</p>
                </Col>
                <Col xs={24} sm={12}>
                  <p><strong>开放时间：</strong>公休日 09:00-18:00</p>
                  <p><strong>状态：</strong>
                    <span style={{ color: selectedLocation.is_available ? '#52c41a' : '#999' }}>
                      {selectedLocation.is_available ? '可用' : '不可用'}
                    </span>
                  </p>
                </Col>
              </Row>
              {selectedLocation.description && (
                <p style={{ marginTop: '8px' }}>
                  <strong>描述：</strong>{selectedLocation.description}
                </p>
              )}
            </div>
          )}

          <Form.Item
            name="visit_date"
            label="访问日期"
            rules={[{ required: true, message: '请选择访问日期' }]}
          >
            <DatePicker
              style={{ width: '100%' }}
              size="large"
              disabledDate={disabledDate}
              format="YYYY-MM-DD"
            />
          </Form.Item>

          <Row gutter={16}>
            <Col xs={24} sm={12}>
              <Form.Item
                name="start_time"
                label="开始时间"
                rules={[
                  { required: true, message: '请选择开始时间' },
                  ({ getFieldValue }) => ({
                    validator(_, value) {
                      if (!value) return Promise.resolve()
                      const hour = value.hour()
                      if (hour < 9 || hour >= 18) {
                        return Promise.reject(new Error('开始时间必须在 09:00-18:00 之间'))
                      }
                      return Promise.resolve()
                    }
                  })
                ]}
              >
                <TimePicker
                  style={{ width: '100%' }}
                  size="large"
                  format="HH:mm"
                  disabledTime={disabledTime}
                />
              </Form.Item>
            </Col>
            <Col xs={24} sm={12}>
              <Form.Item
                name="end_time"
                label="结束时间"
                rules={[
                  { required: true, message: '请选择结束时间' },
                  ({ getFieldValue }) => ({
                    validator(_, value) {
                      if (!value) return Promise.resolve()
                      const hour = value.hour()
                      if (hour < 9 || hour > 18) {
                        return Promise.reject(new Error('结束时间必须在 09:00-18:00 之间'))
                      }
                      const startTime = getFieldValue('start_time')
                      if (startTime && value && value.isBefore(startTime)) {
                        return Promise.reject(new Error('结束时间必须晚于开始时间'))
                      }
                      return Promise.resolve()
                    }
                  })
                ]}
              >
                <TimePicker
                  style={{ width: '100%' }}
                  size="large"
                  format="HH:mm"
                  disabledTime={disabledTime}
                />
              </Form.Item>
            </Col>
          </Row>

          <Form.Item
            name="visitor_count"
            label="访客人数"
            rules={[
              { required: true, message: '请输入访客人数' },
              { type: 'number', min: 1, message: '至少1人' },
              selectedLocation && {
                type: 'number',
                max: selectedLocation.capacity,
                message: `不能超过地点容量 ${selectedLocation.capacity} 人`
              }
            ].filter(Boolean)}
          >
            <InputNumber
              style={{ width: '100%' }}
              size="large"
              min={1}
              max={selectedLocation?.capacity}
              placeholder="请输入访客人数"
            />
          </Form.Item>

          <Form.Item
            name="visit_purpose"
            label="访问目的"
            rules={[
              { required: true, message: '请输入访问目的' },
              { max: 500, message: '最多500个字符' }
            ]}
          >
            <TextArea
              rows={4}
              placeholder="请简要说明访问目的..."
              showCount
              maxLength={500}
            />
          </Form.Item>

          <Form.Item>
            <Space style={{ width: '100%', justifyContent: 'flex-end' }}>
              <Button size="large" onClick={() => navigate('/dashboard/reservations')}>
                取消
              </Button>
              <Button type="primary" size="large" htmlType="submit" loading={loading}>
                提交预约
              </Button>
            </Space>
          </Form.Item>
        </Form>
      </Card>
    </div>
  )
}

export default CreateReservation

