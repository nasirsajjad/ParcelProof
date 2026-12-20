import api from './api';

export const reportService = {
  async getSummary(params = {}) {
    const response = await api.get('/reports/summary', { params });
    return response.data;
  },
  async exportParcels(params = {}) {
    const response = await api.get('/reports/parcels.csv', { params, responseType: 'blob' });
    return response.data;
  },
};

export default reportService;
