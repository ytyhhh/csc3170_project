import { useState } from 'react'
import './Modal.css'
import { authAPI } from '../services/api'

function RegisterModal({ onClose, onSuccess, onSwitchToLogin, showToast }) {
  const [formData, setFormData] = useState({
    username: '',
    password: '',
    email: '',
    phone: '',
    affiliation: '家长'
  })
  const [loading, setLoading] = useState(false)

  const handleChange = (e) => {
    setFormData({
      ...formData,
      [e.target.name]: e.target.value
    })
  }

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)

    try {
      const response = await authAPI.register(formData)

      if (response.code === 201) {
        onSuccess()
      }
    } catch (error) {
      const message = typeof error === 'string' ? error : error?.message || '网络错误'
      showToast(`❌ 注册失败：${message}`, 'error')
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="modal active" onClick={onClose}>
      <div className="modal-content" onClick={(e) => e.stopPropagation()}>
        <button className="close-btn" onClick={onClose}>
          &times;
        </button>
        <div className="modal-header">
          <h2 className="modal-title">新用户注册</h2>
          <p className="modal-subtitle">User Registration</p>
        </div>
        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label>用户名 Username</label>
            <input
              type="text"
              name="username"
              value={formData.username}
              onChange={handleChange}
              placeholder="3-50个字符，仅字母数字下划线"
              required
              disabled={loading}
            />
          </div>
          <div className="form-group">
            <label>密码 Password</label>
            <input
              type="password"
              name="password"
              value={formData.password}
              onChange={handleChange}
              placeholder="至少6位"
              required
              disabled={loading}
            />
          </div>
          <div className="form-group">
            <label>邮箱 Email</label>
            <input
              type="email"
              name="email"
              value={formData.email}
              onChange={handleChange}
              placeholder="example@cuhk.edu.cn"
              required
              disabled={loading}
            />
          </div>
          <div className="form-group">
            <label>手机号 Phone</label>
            <input
              type="tel"
              name="phone"
              value={formData.phone}
              onChange={handleChange}
              placeholder="13900000000"
              required
              disabled={loading}
            />
          </div>
          <div className="form-group">
            <label>所属单位 Affiliation</label>
            <select
              name="affiliation"
              value={formData.affiliation}
              onChange={handleChange}
              disabled={loading}
            >
              <option value="家长">家长 Parent</option>
              <option value="校友">校友 Alumni</option>
              <option value="企业合作伙伴">企业合作伙伴 Partner</option>
              <option value="其他">其他 Other</option>
            </select>
          </div>
          <button type="submit" className="submit-btn" disabled={loading}>
            {loading ? '注册中...' : '注册 Register'}
          </button>
        </form>
        <div className="link-text">
          已有账号？
          <a href="#" onClick={(e) => { e.preventDefault(); onSwitchToLogin() }}>
            立即登录
          </a>
        </div>
      </div>
    </div>
  )
}

export default RegisterModal

