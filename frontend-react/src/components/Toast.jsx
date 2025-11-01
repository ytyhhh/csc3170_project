import './Toast.css'

function Toast({ message, type = 'success' }) {
  return (
    <div className={`toast ${type} show`}>
      {message}
    </div>
  )
}

export default Toast

