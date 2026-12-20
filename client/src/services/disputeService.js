import api from './api';

export const disputeService = {
  async getDisputes(params = {}) {
    const response = await api.get('/disputes', { params });
    return response.data;
  },
  async getDispute(id) {
    const response = await api.get(`/disputes/${id}`);
    return response.data;
  },
  async createDispute(data) {
    const response = await api.post('/disputes', data);
    return response.data;
  },
  async updateDispute(id, data) {
    const response = await api.put(`/disputes/${id}`, data);
    return response.data;
  },
  async deleteDispute(id) {
    const response = await api.delete(`/disputes/${id}`);
    return response.data;
  },
};

export default disputeService;
