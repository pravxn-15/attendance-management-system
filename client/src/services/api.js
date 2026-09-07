import axios from 'axios';
import toast from 'react-hot-toast';
const api = axios.create({ baseURL: '/api', headers: { 'Content-Type': 'application/json' } });
api.interceptors.request.use((c) => { const t = localStorage.getItem('token'); if (t) c.headers.Authorization = `Bearer ${t}`; return c; });
api.interceptors.response.use((r) => r, (e) => {
  const s = e.response?.status, m = e.response?.data?.message || 'Something went wrong';
  if (s === 401 && !window.location.pathname.startsWith('/login')) { localStorage.clear(); window.location.href = '/login'; }
  else if (s >= 500) toast.error('Server error. Please try again later.');
  else if (m && s !== 404) toast.error(m);
  return Promise.reject(e);
});
export default api;
