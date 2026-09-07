const classService = require('../services/classService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.list   = catchAsync(async (req, res) => apiResponse.success(res, await classService.listClasses(req.query)));
exports.get    = catchAsync(async (req, res) => apiResponse.success(res, await classService.getClass(req.params.id)));
exports.create = catchAsync(async (req, res) => apiResponse.success(res, await classService.createClass(req.body), 'Class created successfully', 201));
exports.update = catchAsync(async (req, res) => apiResponse.success(res, await classService.updateClass(req.params.id, req.body), 'Class updated successfully'));
exports.remove = catchAsync(async (req, res) => { await classService.deleteClass(req.params.id); apiResponse.success(res, null, 'Class deleted successfully'); });
