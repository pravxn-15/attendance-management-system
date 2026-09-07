import api from './api';
export const studentService = {
  list: (p) => api.get('/students', { params: p }).then(r => r.data.data),
  get: (id) => api.get(`/students/${id}`).then(r => r.data.data),
  create: (p) => api.post('/students', p).then(r => r.data.data),
  update: (id, p) => api.put(`/students/${id}`, p).then(r => r.data.data),
  remove: (id) => api.delete(`/students/${id}`).then(r => r.data.data),
};
