import api from './api';
export const attendanceService = {
  list: (p) => api.get('/attendance', { params: p }).then(r => r.data.data),
  getForMarking: (classId) => api.get('/attendance/mark', { params: { classId } }).then(r => r.data.data),
  mark: (p) => api.post('/attendance', p).then(r => r.data.data),
};
