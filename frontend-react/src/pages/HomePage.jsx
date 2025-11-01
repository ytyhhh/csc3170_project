import React from 'react'
import './HomePage.css'

function HomePage({ onShowLogin, user }) {
  return (
    <>
      {/* 顶部导航栏 */}
      <div className="top-header">
        <div className="logo-section">
          <img src="/white-logo-4.png" alt="CUHK-Shenzhen Logo" className="logo-img" />
        </div>
        {user && (
          <div className="user-info">
            <span>欢迎，{user.username}</span>
          </div>
        )}
      </div>

      {/* 主页面 */}
      <div className="hero-section">
        <div className="hero-overlay"></div>
        <div className="hero-content">
          <h1 className="main-title">
            香港中文大学（深圳）访客管理系统
          </h1>
          <p className="sub-title">
            CUHK-Shenzhen Visitor Management System
          </p>
          <button className="login-btn" onClick={user ? () => window.location.href = '/dashboard' : onShowLogin}>
            {user ? 'Dashboard' : 'Login'}
          </button>
        </div>
        <div className="footer-info">
          访客管理系统 Visitor Management System | © 2025 TianyangYao
        </div>
      </div>
    </>
  )
}

export default HomePage

