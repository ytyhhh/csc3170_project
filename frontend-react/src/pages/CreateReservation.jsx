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
    return current && current < dayjs().startOf('day')
  }

  return (
    <div className="slide-up">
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
              <Row gutter={16}>
                <Col span={12}>
                  <p><strong>建筑：</strong>{selectedLocation.building}</p>
                  <p><strong>容量：</strong>{selectedLocation.capacity} 人</p>
                </Col>
                <Col span={12}>
                  <p><strong>开放时间：</strong>{selectedLocation.opening_time && selectedLocation.closing_time 
                    ? `${selectedLocation.opening_time} - ${selectedLocation.closing_time}`
                    : '全天开放'}</p>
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
            <Col span={12}>
              <Form.Item
                name="start_time"
                label="开始时间"
                rules={[{ required: true, message: '请选择开始时间' }]}
              >
                <TimePicker
                  style={{ width: '100%' }}
                  size="large"
                  format="HH:mm"
                />
              </Form.Item>
            </Col>
            <Col span={12}>
              <Form.Item
                name="end_time"
                label="结束时间"
                rules={[{ required: true, message: '请选择结束时间' }]}
              >
                <TimePicker
                  style={{ width: '100%' }}
                  size="large"
                  format="HH:mm"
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

