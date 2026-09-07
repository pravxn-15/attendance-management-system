const studentService = require('../services/studentService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.list = catchAsync(async (req, res) => apiResponse.success(res,
  await studentService.listStudents(req.query, { page: Number(req.query.page)||1, limit: Number(req.query.limit)||20 })));
exports.get = catchAsync(async (req, res) => apiResponse.success(res, await studentService.getStudent(req.params.id)));
exports.create = catchAsync(async (req, res) => apiResponse.success(res, await studentService.createStudent(req.body), 'Student added successfully', 201));
exports.update = catchAsync(async (req, res) => apiResponse.success(res, await studentService.updateStudent(req.params.id, req.body), 'Student updated successfully'));
exports.remove = catchAsync(async (req, res) => { await studentService.deleteStudent(req.params.id); apiResponse.success(res, null, 'Student deleted successfully'); });
