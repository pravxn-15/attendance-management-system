import api from './api';
export const authService = {
  login: (c) => api.post('/auth/login', c).then(r => r.data.data),
  me: () => api.get('/auth/me').then(r => r.data.data),
};
