import api from './api';
export const classService = {
  list: () => api.get('/classes').then(r => r.data.data),
  create: (p) => api.post('/classes', p).then(r => r.data.data),
  update: (id, p) => api.put(`/classes/${id}`, p).then(r => r.data.data),
  remove: (id) => api.delete(`/classes/${id}`).then(r => r.data.data),
};
