const dashboardService = require('../services/dashboardService');
const Student = require('../models/Student');
const AppError = require('../utils/AppError');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.admin = catchAsync(async (_req, res) => apiResponse.success(res, await dashboardService.adminOverview()));
exports.student = catchAsync(async (req, res) => {
  const s = await Student.findOne({ userId: req.user.id });
  if (!s) throw new AppError('Student profile not found', 404);
  apiResponse.success(res, await dashboardService.studentOverview(s._id));
});
