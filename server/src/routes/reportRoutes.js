const express = require('express');
const { protect } = require('../middleware/auth');
const { getReport, exportParcelsCsv } = require('../controllers/reportController');

const router = express.Router();
router.use(protect);
router.get('/summary', getReport);
router.get('/parcels.csv', exportParcelsCsv);

module.exports = router;
