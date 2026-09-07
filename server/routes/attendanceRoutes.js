const router = require('express').Router();
const c = require('../controllers/attendanceController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { attendanceValidator } = require('../validators/attendanceValidator');

router.get('/', protect, c.list);
router.get('/mark', protect, authorize('admin'), c.getForMarking);
router.post('/', protect, authorize('admin'), attendanceValidator, validate, c.create);
module.exports = router;
