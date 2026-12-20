import api from './api';

export const returnService = {
  async getReturns(params = {}) {
    const response = await api.get('/returns', { params });
    return response.data;
  },
  async getReturn(id) {
    const response = await api.get(`/returns/${id}`);
    return response.data;
  },
  async createReturn(data) {
    const response = await api.post('/returns', data);
    return response.data;
  },
  async updateReturn(id, data) {
    const response = await api.put(`/returns/${id}`, data);
    return response.data;
  },
  async deleteReturn(id) {
    const response = await api.delete(`/returns/${id}`);
    return response.data;
  },
};

export default returnService;
