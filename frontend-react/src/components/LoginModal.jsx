import { useState } from 'react'
import './Modal.css'
import { authAPI } from '../services/api'

function LoginModal({ onClose, onSuccess, onSwitchToRegister, showToast }) {
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [loading, setLoading] = useState(false)

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)

    try {
      const response = await authAPI.login({ username, password })

      if (response.code === 200) {
        const { token, user } = response.data
        localStorage.setItem('token', token)
        localStorage.setItem('user', JSON.stringify(user))
        // 传递完整数据给onSuccess
        onSuccess({ ...user, token })
      } else {
        showToast(`❌ 登录失败：${response.message || '未知错误'}`, 'error')
      }
    } catch (error) {
      const message = typeof error === 'string' ? error : error?.message || '网络错误'
      showToast(`❌ 登录失败：${message}`, 'error')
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
          <h2 className="modal-title">用户登录</h2>
          <p className="modal-subtitle">User Login</p>
        </div>
        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label>用户名 Username</label>
            <input
              type="text"
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              placeholder="请输入用户名"
              required
              disabled={loading}
            />
          </div>
          <div className="form-group">
            <label>密码 Password</label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="请输入密码"
              required
              disabled={loading}
            />
          </div>
          <button type="submit" className="submit-btn" disabled={loading}>
            {loading ? '登录中...' : '登录 Login'}
          </button>
        </form>
        <div className="link-text">
          还没有账号？
          <a href="#" onClick={(e) => { e.preventDefault(); onSwitchToRegister() }}>
            立即注册
          </a>
        </div>
        <div className="link-text" style={{ marginTop: '15px', fontSize: '0.85em', color: '#999' }}>
          管理员：admin_test / admin123<br />
          员工：staff_test / admin123<br />
          访客：zhang_parent / visitor123
        </div>
      </div>
    </div>
  )
}

export default LoginModal

