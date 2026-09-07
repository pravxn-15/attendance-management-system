const Attendance = require('../models/Attendance');
const Student = require('../models/Student');
const Class = require('../models/Class');
const { calculatePercentage, buildSubjectStats } = require('../utils/attendance');

const sDay = (d=new Date()) => { const x=new Date(d); x.setHours(0,0,0,0); return x; };
const eDay = (d=new Date()) => { const x=new Date(d); x.setHours(23,59,59,999); return x; };

exports.adminOverview = async () => {
  const [totalStudents, totalClasses, today] = await Promise.all([
    Student.countDocuments({ status: 'active' }),
    Class.countDocuments({ status: 'active' }),
    Attendance.find({ date: { $gte: sDay(), $lte: eDay() } }),
  ]);
  const todayPresent = today.filter(r => r.status === 'present').length;
  const todayAbsent  = today.filter(r => r.status === 'absent').length;

  const weekStart = new Date(); weekStart.setDate(weekStart.getDate()-6); weekStart.setHours(0,0,0,0);
  const weekly = await Attendance.find({ date: { $gte: weekStart } });
  const map = new Map();
  for (let i=0;i<7;i++){ const d=new Date(weekStart); d.setDate(d.getDate()+i); map.set(d.toISOString().slice(0,10),{present:0,absent:0}); }
  for (const r of weekly) { const k = new Date(r.date).toISOString().slice(0,10); if (map.has(k)) { r.status==='present'?map.get(k).present++:map.get(k).absent++; } }

  const classes = await Class.find({ status: 'active' });
  const classStats = await Promise.all(classes.map(async c => {
    const students = await Student.countDocuments({ classId: c._id, status: 'active' });
    const recs = await Attendance.find({ classId: c._id, date: { $gte: weekStart } });
    const present = recs.filter(r => r.status === 'present').length;
    return { className: c.name, section: c.section, students, present, percentage: calculatePercentage(present, recs.length) };
  }));

  return { totalStudents, totalClasses, todayPresent, todayAbsent,
    weeklyTrend: Array.from(map.entries()).map(([date,v]) => ({ date, ...v })),
    classStats };
};

exports.studentOverview = async (studentId) => {
  const records = await Attendance.find({ studentId }).sort({ date: -1 });
  const present = records.filter(r => r.status === 'present').length;
  const absent  = records.filter(r => r.status === 'absent').length;
  const total   = records.length;
  const overall = calculatePercentage(present, total);

  const m = new Map(); const now = new Date();
  for (let i=5;i>=0;i--){ const d=new Date(now.getFullYear(), now.getMonth()-i, 1); m.set(`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}`,{present:0,absent:0}); }
  for (const r of records) { const d=new Date(r.date); const k=`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}`; if (m.has(k)) r.status==='present'?m.get(k).present++:m.get(k).absent++; }

  return { overall, present, absent, total,
    monthly: Array.from(m.entries()).map(([month,v]) => ({ month, ...v })),
    subjectStats: buildSubjectStats(records),
    recent: records.slice(0,5) };
};
