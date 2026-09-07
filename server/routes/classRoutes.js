const router = require('express').Router();
const c = require('../controllers/classController');
const { protect, authorize } = require('../middleware/auth');

router.get('/', protect, c.list);
router.get('/:id', protect, c.get);
router.post('/', protect, authorize('admin'), c.create);
router.put('/:id', protect, authorize('admin'), c.update);
router.delete('/:id', protect, authorize('admin'), c.remove);
module.exports = router;
