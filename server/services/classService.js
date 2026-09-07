const Class = require('../models/Class');
const Student = require('../models/Student');
const AppError = require('../utils/AppError');

exports.listClasses = async (f = {}) => {
  const q = {};
  if (f.department) q.department = f.department;
  if (f.status) q.status = f.status;
  return Class.find(q).sort({ name: 1 });
};
exports.getClass = async (id) => { const c = await Class.findById(id); if (!c) throw new AppError('Class not found', 404); return c; };
exports.createClass = async (p) => Class.create(p);
exports.updateClass = async (id, p) => {
  const c = await Class.findByIdAndUpdate(id, p, { new: true, runValidators: true });
  if (!c) throw new AppError('Class not found', 404);
  return c;
};
exports.deleteClass = async (id) => {
  const n = await Student.countDocuments({ classId: id });
  if (n > 0) throw new AppError(`Cannot delete class with ${n} assigned students`, 400);
  const c = await Class.findByIdAndDelete(id);
  if (!c) throw new AppError('Class not found', 404);
};
