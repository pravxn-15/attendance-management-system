const router = require('express').Router();
const c = require('../controllers/reportController');
const { protect, authorize } = require('../middleware/auth');

router.get('/daily', protect, authorize('admin'), c.daily);
router.get('/monthly', protect, authorize('admin'), c.monthly);
router.get('/student/:id', protect, c.student);
module.exports = router;
