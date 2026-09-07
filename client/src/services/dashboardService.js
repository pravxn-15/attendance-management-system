import api from './api';
export const dashboardService = {
  admin: () => api.get('/dashboard/admin').then(r => r.data.data),
  student: () => api.get('/dashboard/student').then(r => r.data.data),
};
