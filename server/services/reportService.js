const Attendance = require('../models/Attendance');
const Student = require('../models/Student');
const Class = require('../models/Class');
const AppError = require('../utils/AppError');
const { calculatePercentage, buildSubjectStats } = require('../utils/attendance');

const sDay = d => { const x=new Date(d); x.setHours(0,0,0,0); return x; };
const eDay = d => { const x=new Date(d); x.setHours(23,59,59,999); return x; };

exports.dailyReport = async ({ date, classId, subject }) => {
  const cls = await Class.findById(classId);
  if (!cls) throw new AppError('Class not found', 404);
  const ds = sDay(date), de = eDay(date);
  const [students, records] = await Promise.all([
    Student.find({ classId, status: 'active' }),
    Attendance.find({ classId, subject, date: { $gte: ds, $lte: de } }),
  ]);
  const m = new Map(records.map(r => [r.studentId.toString(), r.status]));
  const total = students.length;
  const present = records.filter(r => r.status === 'present').length;
  return { class: cls, subject, date: ds, total, present, absent: total - present,
    percentage: calculatePercentage(present, total),
    details: students.map(s => ({ studentId: s.studentId, name: s.name, status: m.get(s._id.toString()) || 'not marked' })) };
};

exports.monthlyReport = async ({ month, year, classId, subject }) => {
  const cls = await Class.findById(classId);
  if (!cls) throw new AppError('Class not found', 404);
  const s = new Date(year, month-1, 1), e = new Date(year, month, 1);
  const records = await Attendance.find({ classId, subject, date: { $gte: s, $lt: e } });
  const workingDays = new Set(records.map(r => new Date(r.date).toDateString())).size;
  const present = records.filter(r => r.status === 'present').length;
  const total = records.length;
  return { class: cls, subject, month, year, workingDays, total, present, absent: total - present,
    percentage: calculatePercentage(present, total) };
};

exports.studentReport = async (studentId) => {
  const student = await Student.findById(studentId).populate('classId');
  if (!student) throw new AppError('Student not found', 404);
  const records = await Attendance.find({ studentId }).sort({ date: -1 });
  const present = records.filter(r => r.status === 'present').length;
  const total = records.length;
  const m = new Map();
  for (const r of records) { const d=new Date(r.date); const k=`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}`;
    if (!m.has(k)) m.set(k,{present:0,absent:0}); r.status==='present'?m.get(k).present++:m.get(k).absent++; }
  return { student, overall: calculatePercentage(present,total), present, absent, total,
    subjectStats: buildSubjectStats(records),
    monthly: Array.from(m.entries()).sort(([a],[b]) => a.localeCompare(b)).map(([month,v]) => ({ month, ...v })),
    history: records };
};
