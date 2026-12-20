const express = require('express');
const { protect } = require('../middleware/auth');
const {
  getDisputes,
  getDispute,
  createDispute,
  updateDispute,
  deleteDispute,
} = require('../controllers/disputeController');

const router = express.Router();
router.use(protect);
router.route('/').get(getDisputes).post(createDispute);
router.route('/:id').get(getDispute).put(updateDispute).delete(deleteDispute);

module.exports = router;
