const router = require('express').Router();
const c = require('../controllers/dashboardController');
const { protect } = require('../middleware/auth');

router.get('/admin', protect, c.admin);
router.get('/student', protect, c.student);
module.exports = router;
