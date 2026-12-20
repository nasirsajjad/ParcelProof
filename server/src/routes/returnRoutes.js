const express = require('express');
const { protect } = require('../middleware/auth');
const {
  getReturns,
  getReturn,
  createReturn,
  updateReturn,
  deleteReturn,
} = require('../controllers/returnController');

const router = express.Router();
router.use(protect);
router.route('/').get(getReturns).post(createReturn);
router.route('/:id').get(getReturn).put(updateReturn).delete(deleteReturn);

module.exports = router;
