const router = require('express').Router();
const { login, register, getMe } = require('../controllers/authController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { loginValidator, registerValidator } = require('../validators/authValidator');

router.post('/login', loginValidator, validate, login);
router.post('/register', protect, authorize('admin'), registerValidator, validate, register);
router.get('/me', protect, getMe);
module.exports = router;
