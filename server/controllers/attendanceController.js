const attendanceService = require('../services/attendanceService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.getForMarking = catchAsync(async (req, res) => apiResponse.success(res, await attendanceService.getStudentsForMarking(req.query.classId)));
exports.list = catchAsync(async (req, res) => apiResponse.success(res,
  await attendanceService.getAttendance(req.query, { page: Number(req.query.page)||1, limit: Number(req.query.limit)||50 })));
exports.create = catchAsync(async (req, res) => apiResponse.success(res,
  await attendanceService.markAttendance({ ...req.body, markedBy: req.user.id }), 'Attendance saved successfully', 201));
