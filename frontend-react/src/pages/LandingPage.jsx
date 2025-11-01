import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Modal, Form, Input, Button, Select, message } from 'antd'
import { UserOutlined, LockOutlined, MailOutlined, PhoneOutlined } from '@ant-design/icons'
import { authAPI } from '../services/api'
import { useAuthStore } from '../store/authStore'
import './LandingPage.css'

const { Option } = Select

function LandingPage() {
  const [loginModalVisible, setLoginModalVisible] = useState(false)
  const [registerModalVisible, setRegisterModalVisible] = useState(false)
  const [loginForm] = Form.useForm()
  const [registerForm] = Form.useForm()
  const [loading, setLoading] = useState(false)
  const navigate = useNavigate()
  const { login } = useAuthStore()

  const handleLogin = async (values) => {
    setLoading(true)
    try {
      const response = await authAPI.login(values)
      login(response.data.user, response.data.token)
      message.success('登录成功！')
      setLoginModalVisible(false)
      navigate('/dashboard')
    } catch (error) {
      message.error(error.message || '登录失败')
    } finally {
      setLoading(false)
    }
  }

  const handleRegister = async (values) => {
    setLoading(true)
    try {
      await authAPI.register(values)
      message.success('注册成功！请登录')
      setRegisterModalVisible(false)
      registerForm.resetFields()
      setLoginModalVisible(true)
    } catch (error) {
      message.error(error.message || '注册失败')
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="landing-page">
      {/* Top Header */}
      <div className="top-header">
        <div className="logo-section">
          <div className="logo">港中大</div>
          <div className="school-name">
            <div>香港中文大学（深圳）</div>
            <div className="school-name-en">The Chinese University of Hong Kong, Shenzhen</div>
          </div>
        </div>
      </div>

      {/* Hero Section */}
      <div className="hero-section">
        <div className="hero-overlay"></div>
        <div className="hero-content">
          <h1 className="main-title">香港中文大学（深圳）网上办事服务大厅</h1>
          <p className="sub-title">Online Services of The Chinese University of Hong Kong, Shenzhen</p>
          <Button
            type="primary"
            size="large"
            className="login-btn"
            onClick={() => setLoginModalVisible(true)}
          >
            Login
          </Button>
        </div>
        <div className="footer-info">
          访客管理系统 Visitor Management System | © 2025 CUHK-Shenzhen
        </div>
      </div>

      {/* Login Modal */}
      <Modal
        title={
          <div style={{ textAlign: 'center' }}>
            <div style={{ fontSize: '24px', color: '#6b2c91', fontWeight: 500 }}>用户登录</div>
            <div style={{ fontSize: '14px', color: '#999', marginTop: '8px' }}>User Login</div>
          </div>
        }
        open={loginModalVisible}
        onCancel={() => setLoginModalVisible(false)}
        footer={null}
        width={450}
        centered
      >
        <Form
          form={loginForm}
          onFinish={handleLogin}
          layout="vertical"
          style={{ marginTop: '30px' }}
        >
          <Form.Item
            name="username"
            label="用户名 Username"
            rules={[{ required: true, message: '请输入用户名' }]}
          >
            <Input
              prefix={<UserOutlined />}
              placeholder="请输入用户名"
              size="large"
            />
          </Form.Item>

          <Form.Item
            name="password"
            label="密码 Password"
            rules={[{ required: true, message: '请输入密码' }]}
          >
            <Input.Password
              prefix={<LockOutlined />}
              placeholder="请输入密码"
              size="large"
            />
          </Form.Item>

          <Form.Item>
            <Button
              type="primary"
              htmlType="submit"
              size="large"
              block
              loading={loading}
            >
              登录 Login
            </Button>
          </Form.Item>

          <div style={{ textAlign: 'center', color: '#666' }}>
            还没有账号？
            <Button
              type="link"
              onClick={() => {
                setLoginModalVisible(false)
                setRegisterModalVisible(true)
              }}
            >
              立即注册
            </Button>
          </div>

          <div style={{ textAlign: 'center', marginTop: '15px', fontSize: '12px', color: '#999' }}>
            测试账号：admin / admin123<br />
            访客账号：zhang_parent / visitor123
          </div>
        </Form>
      </Modal>

      {/* Register Modal */}
      <Modal
        title={
          <div style={{ textAlign: 'center' }}>
            <div style={{ fontSize: '24px', color: '#6b2c91', fontWeight: 500 }}>新用户注册</div>
            <div style={{ fontSize: '14px', color: '#999', marginTop: '8px' }}>User Registration</div>
          </div>
        }
        open={registerModalVisible}
        onCancel={() => setRegisterModalVisible(false)}
        footer={null}
        width={450}
        centered
      >
        <Form
          form={registerForm}
          onFinish={handleRegister}
          layout="vertical"
          style={{ marginTop: '30px' }}
        >
          <Form.Item
            name="username"
            label="用户名 Username"
            rules={[
              { required: true, message: '请输入用户名' },
              { min: 3, max: 50, message: '用户名长度3-50个字符' },
              { pattern: /^[a-zA-Z0-9_]+$/, message: '只能包含字母、数字和下划线' }
            ]}
          >
            <Input prefix={<UserOutlined />} placeholder="3-50个字符" size="large" />
          </Form.Item>

          <Form.Item
            name="password"
            label="密码 Password"
            rules={[
              { required: true, message: '请输入密码' },
              { min: 6, message: '密码至少6位' }
            ]}
          >
            <Input.Password prefix={<LockOutlined />} placeholder="至少6位" size="large" />
          </Form.Item>

          <Form.Item
            name="email"
            label="邮箱 Email"
            rules={[
              { required: true, message: '请输入邮箱' },
              { type: 'email', message: '请输入有效的邮箱地址' }
            ]}
          >
            <Input prefix={<MailOutlined />} placeholder="example@cuhk.edu.cn" size="large" />
          </Form.Item>

          <Form.Item
            name="phone"
            label="手机号 Phone"
            rules={[
              { required: true, message: '请输入手机号' },
              { pattern: /^1[3-9]\d{9}$/, message: '请输入有效的手机号' }
            ]}
          >
            <Input prefix={<PhoneOutlined />} placeholder="13900000000" size="large" />
          </Form.Item>

          <Form.Item
            name="affiliation"
            label="所属单位 Affiliation"
            rules={[{ required: true, message: '请选择所属单位' }]}
          >
            <Select placeholder="请选择" size="large">
              <Option value="家长">家长 Parent</Option>
              <Option value="校友">校友 Alumni</Option>
              <Option value="企业合作伙伴">企业合作伙伴 Partner</Option>
              <Option value="其他">其他 Other</Option>
            </Select>
          </Form.Item>

          <Form.Item>
            <Button
              type="primary"
              htmlType="submit"
              size="large"
              block
              loading={loading}
            >
              注册 Register
            </Button>
          </Form.Item>

          <div style={{ textAlign: 'center', color: '#666' }}>
            已有账号？
            <Button
              type="link"
              onClick={() => {
                setRegisterModalVisible(false)
                setLoginModalVisible(true)
              }}
            >
              立即登录
            </Button>
          </div>
        </Form>
      </Modal>
    </div>
  )
}

export default LandingPage

