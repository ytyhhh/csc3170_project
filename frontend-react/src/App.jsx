import { useState, useEffect } from 'react'
import { BrowserRouter, Routes, Route, Navigate, useNavigate } from 'react-router-dom'
import HomePage from './pages/HomePage'
import DashboardLayout from './layouts/DashboardLayout'
import Dashboard from './pages/Dashboard'
import MyReservations from './pages/MyReservations'
import CreateReservation from './pages/CreateReservation'
import Locations from './pages/Locations'
import Notifications from './pages/Notifications'
import CheckIn from './pages/CheckIn'
import Analytics from './pages/Analytics'
import AdminReservations from './pages/admin/AdminReservations'
import AdminReports from './pages/admin/AdminReports'
import AdminBlacklist from './pages/admin/AdminBlacklist'
import LoginModal from './components/LoginModal'
import RegisterModal from './components/RegisterModal'
import Toast from './components/Toast'
import { useAuthStore } from './store/authStore'
import { useTranslation } from 'react-i18next'
import './App.css'

// 受保护的路由组件
function ProtectedRoute({ children }) {
  const { isAuthenticated } = useAuthStore()
  return isAuthenticated ? children : <Navigate to="/" replace />
}

// 主页路由组件
function HomePageRoute() {
  const [showLoginModal, setShowLoginModal] = useState(false)
  const [showRegisterModal, setShowRegisterModal] = useState(false)
  const [toast, setToast] = useState({ show: false, message: '', type: 'success' })
  const { user, isAuthenticated } = useAuthStore()
  const navigate = useNavigate()
  const { i18n } = useTranslation()

  // 如果已登录，重定向到Dashboard
  useEffect(() => {
    if (isAuthenticated) {
      navigate('/dashboard')
    }
  }, [isAuthenticated, navigate])

  const showToast = (message, type = 'success') => {
    setToast({ show: true, message, type })
    setTimeout(() => {
      setToast({ show: false, message: '', type: 'success' })
    }, 3000)
  }

  const handleLoginSuccess = (userData) => {
    // userData包含user和token
    const token = userData.token || localStorage.getItem('token')
    const user = { ...userData }
    delete user.token // 移除token，只保留user信息
    
    // 只有visitor可以切换语言，其他角色强制使用中文
    if (user.role !== 'visitor') {
      i18n.changeLanguage('zh')
    }
    
    useAuthStore.getState().login(user, token)
    setShowLoginModal(false)
    showToast(`✅ 登录成功！欢迎 ${user.username}`, 'success')
    navigate('/dashboard')
  }

  const handleRegisterSuccess = () => {
    setShowRegisterModal(false)
    setShowLoginModal(true)
    showToast('✅ 注册成功！请登录', 'success')
  }

  const switchToRegister = () => {
    setShowLoginModal(false)
    setShowRegisterModal(true)
  }

  const switchToLogin = () => {
    setShowRegisterModal(false)
    setShowLoginModal(true)
  }

  return (
    <>
      <HomePage 
        onShowLogin={() => setShowLoginModal(true)} 
        user={user}
      />
      
      {showLoginModal && (
        <LoginModal
          onClose={() => setShowLoginModal(false)}
          onSuccess={handleLoginSuccess}
          onSwitchToRegister={switchToRegister}
          showToast={showToast}
        />
      )}

      {showRegisterModal && (
        <RegisterModal
          onClose={() => setShowRegisterModal(false)}
          onSuccess={handleRegisterSuccess}
          onSwitchToLogin={switchToLogin}
          showToast={showToast}
        />
      )}

      {toast.show && (
        <Toast message={toast.message} type={toast.type} />
      )}
    </>
  )
}

function App() {
  // 初始化：从localStorage恢复登录状态
  useEffect(() => {
    const token = localStorage.getItem('token')
    const userStr = localStorage.getItem('user')
    if (token && userStr) {
      try {
        const user = JSON.parse(userStr)
        useAuthStore.getState().login(user, token)
      } catch (e) {
        console.error('Failed to restore auth state:', e)
      }
    }
  }, [])

  return (
    <BrowserRouter>
    <Routes>
        <Route path="/" element={<HomePageRoute />} />
      <Route
        path="/dashboard"
        element={
            <ProtectedRoute>
            <DashboardLayout />
            </ProtectedRoute>
        }
      >
        <Route index element={<Dashboard />} />
        <Route path="reservations" element={<MyReservations />} />
        <Route path="reservations/create" element={<CreateReservation />} />
        <Route path="locations" element={<Locations />} />
        <Route path="notifications" element={<Notifications />} />
        <Route path="checkin" element={<CheckIn />} />
        <Route path="analytics" element={<Analytics />} />
            <Route path="admin/reservations" element={<AdminReservations />} />
            <Route path="admin/reports" element={<AdminReports />} />
            <Route path="admin/blacklist" element={<AdminBlacklist />} />
      </Route>
        <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
    </BrowserRouter>
  )
}

export default App
