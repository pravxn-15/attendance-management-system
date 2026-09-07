const router = require('express').Router();
const c = require('../controllers/studentController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { studentValidator, updateStudentValidator } = require('../validators/studentValidator');

router.get('/', protect, authorize('admin'), c.list);
router.get('/:id', protect, c.get);
router.post('/', protect, authorize('admin'), studentValidator, validate, c.create);
router.put('/:id', protect, authorize('admin'), updateStudentValidator, validate, c.update);
router.delete('/:id', protect, authorize('admin'), c.remove);
module.exports = router;
