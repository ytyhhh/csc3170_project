import { useState, useEffect } from 'react'
import { Card, Form, Select, DatePicker, TimePicker, InputNumber, Input, Button, message, Row, Col, Space } from 'antd'
import { CalendarOutlined } from '@ant-design/icons'
import { useNavigate, useLocation } from 'react-router-dom'
import { reservationsAPI, locationsAPI } from '../services/api'
import { useTranslation } from 'react-i18next'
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
  const { t, i18n } = useTranslation()

  // 根据当前语言获取地点名称
  const getLocationName = (loc) => {
    return i18n.language === 'en' && loc.location_name_en 
      ? loc.location_name_en 
      : loc.location_name
  }

  // 根据当前语言获取建筑名称
  const getBuildingName = (loc) => {
    return i18n.language === 'en' && loc.building_en 
      ? loc.building_en 
      : loc.building
  }

  // 根据当前语言获取描述
  const getDescription = (loc) => {
    return i18n.language === 'en' && loc.description_en 
      ? loc.description_en 
      : loc.description
  }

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
      message.error(t('locations.fetchFailed') || '获取地点列表失败')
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
      message.success(t('createReservation.createSuccess'))
      navigate('/dashboard/reservations')
    } catch (error) {
      message.error(error.message || t('createReservation.createFailed'))
    } finally {
      setLoading(false)
    }
  }

  const disabledDate = (current) => {
    // 不能选择过去的日期
    if (current && current < dayjs().startOf('day')) {
      return true
    }
    // 允许所有日期（包括工作日）- 已移除周末限制以便演示
    // const day = current.day()
    // return day !== 0 && day !== 6  // 0=周日, 6=周六
    return false  // 允许所有未来日期
  }

  const disabledTime = () => {
    return {
      disabledHours: () => {
        // 只允许 9:00 - 18:00，所以禁用 0-8 和 19-23
        const hours = []
        for (let i = 0; i < 9; i++) hours.push(i) // 禁用 0-8 点
        for (let i = 19; i < 24; i++) hours.push(i) // 禁用 19-23 点
        return hours
      },
      disabledMinutes: (selectedHour) => {
        if (selectedHour === 18) { // 18点只能选00分
          const minutes = []
          for (let i = 1; i < 60; i++) minutes.push(i)
          return minutes
        }
        return []
      },
      disabledSeconds: () => [],
    }
  }

  return (
    <div className="slide-up page-container">
      <Card
        title={
          <span>
            <CalendarOutlined style={{ marginRight: '8px' }} />
            {t('createReservation.title')}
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
            <strong>📌 {t('createReservation.notice')}：</strong>{t('createReservation.noticeContent')}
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
            label={t('createReservation.location')}
            rules={[{ required: true, message: t('createReservation.locationRequired') }]}
          >
            <Select
              placeholder={t('createReservation.selectLocation')}
              size="large"
              onChange={handleLocationChange}
              showSearch
              filterOption={(input, option) =>
                option.children.toLowerCase().includes(input.toLowerCase())
              }
            >
              {locations.map(loc => (
                <Option key={loc.location_id} value={loc.location_id}>
                  {getLocationName(loc)}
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
                  <p><strong>{t('locations.building')}：</strong>{getBuildingName(selectedLocation)}</p>
                  <p><strong>{t('locations.capacity')}：</strong>{selectedLocation.capacity} {t('locations.people')}</p>
                </Col>
                <Col xs={24} sm={12}>
                  <p><strong>{t('locations.openingHours')}：</strong>{t('locations.publicHolidays')} 09:00-18:00</p>
                  <p><strong>{t('locations.status')}：</strong>
                    <span style={{ color: selectedLocation.is_available ? '#52c41a' : '#999' }}>
                      {selectedLocation.is_available ? t('locations.available') : t('locations.unavailable')}
                    </span>
                  </p>
                </Col>
              </Row>
              {(selectedLocation.description || selectedLocation.description_en) && (
                <p style={{ marginTop: '8px' }}>
                  <strong>{t('locations.description')}：</strong>{getDescription(selectedLocation)}
                </p>
              )}
            </div>
          )}

          <Form.Item
            name="visit_date"
            label={t('createReservation.visitDate')}
            rules={[{ required: true, message: t('createReservation.dateRequired') }]}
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
                label={t('createReservation.startTime')}
                rules={[
                  { required: true, message: t('createReservation.startTimeRequired') },
                  ({ getFieldValue }) => ({
                    validator(_, value) {
                      if (!value) return Promise.resolve()
                      const hour = value.hour()
                      if (hour < 9 || hour >= 18) {
                        return Promise.reject(new Error(t('createReservation.invalidStartTimeRange')))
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
                label={t('createReservation.endTime')}
                rules={[
                  { required: true, message: t('createReservation.endTimeRequired') },
                  ({ getFieldValue }) => ({
                    validator(_, value) {
                      if (!value) return Promise.resolve()
                      const hour = value.hour()
                      if (hour < 9 || hour > 18) {
                        return Promise.reject(new Error(t('createReservation.invalidEndTimeRange')))
                      }
                      const startTime = getFieldValue('start_time')
                      if (startTime && value && value.isBefore(startTime)) {
                        return Promise.reject(new Error(t('createReservation.endTimeBeforeStartTime')))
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
            label={t('createReservation.visitorCount')}
            rules={[
              { required: true, message: t('createReservation.visitorCountRequired') },
              { type: 'number', min: 1, message: t('createReservation.visitorCountMin') },
              selectedLocation && {
                type: 'number',
                max: selectedLocation.capacity,
                message: t('createReservation.visitorCountMax', { max: selectedLocation.capacity })
              }
            ].filter(Boolean)}
          >
            <InputNumber
              style={{ width: '100%' }}
              size="large"
              min={1}
              max={selectedLocation?.capacity}
              placeholder={t('createReservation.visitorCountPlaceholder')}
            />
          </Form.Item>

          <Form.Item
            name="visit_purpose"
            label={t('createReservation.purpose')}
            rules={[
              { max: 500, message: t('createReservation.purposeMaxLength') }
            ]}
          >
            <TextArea
              rows={4}
              placeholder={t('createReservation.purposePlaceholder')}
              showCount
              maxLength={500}
            />
          </Form.Item>

          <Form.Item>
            <Space style={{ width: '100%', justifyContent: 'flex-end' }}>
              <Button size="large" onClick={() => navigate('/dashboard/reservations')}>
                {t('common.cancel')}
              </Button>
              <Button type="primary" size="large" htmlType="submit" loading={loading}>
                {t('createReservation.submit')}
              </Button>
            </Space>
          </Form.Item>
        </Form>
      </Card>
    </div>
  )
}

export default CreateReservation

