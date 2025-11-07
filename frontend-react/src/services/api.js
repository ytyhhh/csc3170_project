import axios from 'axios'
import { useAuthStore } from '../store/authStore'

const rawBaseUrl = import.meta.env.VITE_API_BASE_URL || '/api/v1'

const API_BASE_URL = rawBaseUrl.endsWith('/')
  ? rawBaseUrl.slice(0, -1)
  : rawBaseUrl

// Create axios instance
const api = axios.create({
  baseURL: API_BASE_URL,
  headers: {
    'Content-Type': 'application/json',
  },
})

// Request interceptor to add token
api.interceptors.request.use(
  (config) => {
    // 优先从store获取，如果没有则从localStorage获取
    const token = useAuthStore.getState().token || localStorage.getItem('token')
    if (token) {
      config.headers.Authorization = `Bearer ${token}`
    }
    return config
  },
  (error) => {
    return Promise.reject(error)
  }
)

// Response interceptor
api.interceptors.response.use(
  (response) => {
    // 如果响应已经是处理过的数据（response.data），直接返回
    // 否则返回response.data
    return response.data || response
  },
  (error) => {
    if (error.response?.status === 401) {
      useAuthStore.getState().logout()
      localStorage.removeItem('token')
      localStorage.removeItem('user')
      window.location.href = '/'
    }
    // 统一错误格式
    const errorData = error.response?.data || error
    if (typeof errorData === 'string') {
      return Promise.reject({ message: errorData })
    }
    return Promise.reject(errorData)
  }
)

// Auth API
export const authAPI = {
  login: (credentials) => api.post('/auth/login', credentials),
  register: (userData) => api.post('/auth/register', userData),
  logout: () => api.post('/auth/logout'),
  getCurrentUser: () => api.get('/auth/me'),
}

// Reservations API
export const reservationsAPI = {
  getMyReservations: (params) => api.get('/reservations/my', { params }),
  getReservationById: (id) => api.get(`/reservations/${id}`),
  createReservation: (data) => api.post('/reservations', data),
  updateReservation: (id, data) => api.put(`/reservations/${id}`, data),
  cancelReservation: (id) => api.delete(`/reservations/${id}`),
}

// Locations API
export const locationsAPI = {
  getLocations: (params) => api.get('/locations', { params }),
  getLocationById: (id) => api.get(`/locations/${id}`),
  updateLocation: (id, data) => api.put(`/locations/${id}`, data),
}

// Notifications API
export const notificationsAPI = {
  getNotifications: (params) => api.get('/notifications', { params }),
  markAsRead: (id) => api.put(`/notifications/${id}/read`),
  markAllAsRead: () => api.put('/notifications/read-all'),
}

// Admin API
export const adminAPI = {
  getPendingReservations: (params) => api.get('/admin/reservations/pending', { params }),
  getAllReservations: (params) => api.get('/admin/reservations', { params }),
  approveReservation: (id, data) => api.post(`/admin/reservations/${id}/approve`, data),
  denyReservation: (id, data) => api.post(`/admin/reservations/${id}/deny`, data),
  getVisitorStats: (params) => api.get('/admin/reports/visitor-stats', { params }),
  getLocationUsage: (params) => api.get('/admin/reports/location-usage', { params }),
}

// Check-in API
export const checkinAPI = {
  getAvailableCheckins: () => api.get('/checkin/available'),
  checkin: (data) => api.post('/checkin', data),
}

// Blacklist API
export const blacklistAPI = {
  getBlacklist: (params) => api.get('/blacklist', { params }),
  addToBlacklist: (data) => api.post('/blacklist', data),
  updateBlacklist: (id, data) => api.put(`/blacklist/${id}`, data),
  removeFromBlacklist: (id) => api.delete(`/blacklist/${id}`),
  checkBlacklistStatus: (userId) => api.get(`/blacklist/check/${userId}`),
}

// Analytics API
export const analyticsAPI = {
  predictTraffic: (params) => api.get('/analytics/traffic/predict', { params }),
  getLocationTrends: (locationId, params) => api.get(`/analytics/location/${locationId}/trends`, { params }),
  getRecommendations: (params) => api.get('/analytics/recommendations', { params }),
  getUserBehavior: () => api.get('/analytics/user/behavior'),
  getHotspots: (params) => api.get('/analytics/hotspots', { params }),
  getHotnessView: () => api.get('/analytics/hotness/view'),
  getCheckinStats: (params) => api.get('/analytics/checkin/stats', { params }),
}

export default api

