import React from 'react'
import ReactDOM from 'react-dom/client'
import App from './App.jsx'
import './i18n/config' // 导入 i18n 配置
import 'antd/dist/reset.css' // Ant Design 5.x 样式
import './index.css'

ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
          <App />
  </React.StrictMode>,
)
