const express = require('express');
const { protect } = require('../middleware/auth');
const { seedDemoData } = require('../controllers/demoSeedController');

const router = express.Router();
router.post('/', protect, seedDemoData);

module.exports = router;
