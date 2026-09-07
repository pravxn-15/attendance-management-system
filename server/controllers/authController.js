const authService = require('../services/authService');
const User = require('../models/User');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.login = catchAsync(async (req, res) => {
  const { user, token } = await authService.login(req.body);
  apiResponse.success(res, { token, user: { id: user._id, email: user.email, role: user.role } }, 'Logged in successfully');
});
exports.register = catchAsync(async (req, res) => {
  const u = await User.create(req.body);
  apiResponse.success(res, { id: u._id, email: u.email, role: u.role }, 'User created', 201);
});
exports.getMe = catchAsync(async (req, res) => apiResponse.success(res, await authService.getMe(req.user.id)));
