const mongoose = require('mongoose');
const Attendance = require('../models/Attendance');
const Student = require('../models/Student');
const Class = require('../models/Class');
const AppError = require('../utils/AppError');

exports.markAttendance = async ({ classId, subject, date, records, markedBy }) => {
  const cls = await Class.findById(classId);
  if (!cls) throw new AppError('Class not found', 404);
  if (!cls.subjects.includes(subject)) throw new AppError(`Subject "${subject}" does not belong to this class`, 400);

  const ids = records.map(r => r.studentId);
  const valid = await Student.find({ _id: { $in: ids }, classId }).select('_id');
  const set = new Set(valid.map(s => s._id.toString()));
  for (const id of ids) if (!set.has(id)) throw new AppError('One or more students do not belong to this class', 400);

  const d = new Date(date); d.setHours(0,0,0,0);
  const ops = records.map(r => ({
    updateOne: {
      filter: { studentId: new mongoose.Types.ObjectId(r.studentId), subject, date: d },
      update: { $set: { classId: new mongoose.Types.ObjectId(classId), status: r.status, markedBy: new mongoose.Types.ObjectId(markedBy) } },
      upsert: true,
    },
  }));
  const res = await Attendance.bulkWrite(ops, { ordered: false });
  return { inserted: res.upsertedCount, updated: res.modifiedCount };
};

exports.getAttendance = async (f = {}, { page = 1, limit = 50 } = {}) => {
  const q = {};
  if (f.classId) q.classId = f.classId;
  if (f.subject) q.subject = f.subject;
  if (f.status) q.status = f.status;
  if (f.studentId) q.studentId = f.studentId;
  if (f.date) {
    const d = new Date(f.date); d.setHours(0,0,0,0);
    const n = new Date(d); n.setDate(n.getDate()+1);
    q.date = { $gte: d, $lt: n };
  }
  if (f.month && f.year) {
    const s = new Date(f.year, f.month-1, 1), e = new Date(f.year, f.month, 1);
    q.date = { $gte: s, $lt: e };
  }
  const skip = (page-1)*limit;
  const [items, total] = await Promise.all([
    Attendance.find(q).populate('studentId','name studentId').populate('classId','name section').sort({ date: -1 }).skip(skip).limit(limit),
    Attendance.countDocuments(q),
  ]);
  return { items, total, page, pages: Math.ceil(total/limit) || 1 };
};

exports.getStudentsForMarking = async (classId) => {
  const cls = await Class.findById(classId);
  if (!cls) throw new AppError('Class not found', 404);
  const students = await Student.find({ classId, status: 'active' }).select('name studentId email').sort({ name: 1 });
  return { class: cls, students };
};
