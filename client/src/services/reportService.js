import api from './api';
export const reportService = {
  daily: (p) => api.get('/reports/daily', { params: p }).then(r => r.data.data),
  monthly: (p) => api.get('/reports/monthly', { params: p }).then(r => r.data.data),
  student: (id) => api.get(`/reports/student/${id}`).then(r => r.data.data),
};
