const reportService = require('../services/reportService');
const Student = require('../models/Student');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.daily   = catchAsync(async (req, res) => apiResponse.success(res, await reportService.dailyReport(req.query)));
exports.monthly = catchAsync(async (req, res) => apiResponse.success(res, await reportService.monthlyReport(req.query)));
exports.student = catchAsync(async (req, res) => {
  let id = req.params.id;
  if (req.user.role === 'student') { const s = await Student.findOne({ userId: req.user.id }); if (s) id = s._id; }
  apiResponse.success(res, await reportService.studentReport(id));
});
