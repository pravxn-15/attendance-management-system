const User = require('../models/User');
const Student = require('../models/Student');
const AppError = require('../utils/AppError');
const { defaultPassword } = require('../utils/constants');

const buildQuery = (f = {}) => {
  const q = {};
  if (f.classId) q.classId = f.classId;
  if (f.department) q.department = f.department;
  if (f.semester) q.semester = Number(f.semester);
  if (f.status) q.status = f.status;
  if (f.email) q.email = f.email;
  if (f.search) { const rx = new RegExp(f.search, 'i'); q.$or = [{ name: rx }, { studentId: rx }, { email: rx }]; }
  return q;
};

exports.listStudents = async (filters, { page = 1, limit = 20 } = {}) => {
  const query = buildQuery(filters);
  const skip = (page - 1) * limit;
  const [items, total] = await Promise.all([
    Student.find(query).populate('classId', 'name department section').sort({ createdAt: -1 }).skip(skip).limit(limit),
    Student.countDocuments(query),
  ]);
  return { items, total, page, pages: Math.ceil(total/limit) || 1 };
};

exports.getStudent = async (id) => {
  const s = await Student.findById(id).populate('classId');
  if (!s) throw new AppError('Student not found', 404);
  return s;
};

exports.createStudent = async (payload) => {
  if (await Student.findOne({ email: payload.email })) throw new AppError('A student with this email already exists', 400);
  const user = await User.create({ email: payload.email, password: defaultPassword, role: 'student' });
  try { return await Student.create({ ...payload, userId: user._id }); }
  catch (e) { await User.findByIdAndDelete(user._id); throw e; }
};

exports.updateStudent = async (id, payload) => {
  const s = await Student.findByIdAndUpdate(id, payload, { new: true, runValidators: true }).populate('classId');
  if (!s) throw new AppError('Student not found', 404);
  if (payload.email) await User.findByIdAndUpdate(s.userId, { email: payload.email });
  return s;
};

exports.deleteStudent = async (id) => {
  const s = await Student.findById(id);
  if (!s) throw new AppError('Student not found', 404);
  await User.findByIdAndDelete(s.userId);
  await s.deleteOne();
};
