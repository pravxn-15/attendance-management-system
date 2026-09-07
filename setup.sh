#!/bin/bash
set -e

# Detect script directory
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

echo "📦 Creating project structure in: $ROOT"

# ---------- Directory structure ----------
mkdir -p server/{config,controllers,middleware,models,routes,services,utils,validators,seed}
mkdir -p client/src/{components/{common,layout},layouts,pages/{admin,student,shared},routes,services,hooks,context,utils}

# ---------- Root files ----------
cat > package.json << 'EOF'
{
  "name": "attendance-management-system",
  "version": "1.0.0",
  "private": true,
  "description": "Student Attendance Management System",
  "scripts": {
    "install:all": "npm install && cd server && npm install && cd ../client && npm install",
    "dev": "concurrently \"npm run server\" \"npm run client\"",
    "server": "cd server && npm run dev",
    "client": "cd client && npm run dev",
    "seed": "cd server && npm run seed"
  },
  "devDependencies": {
    "concurrently": "^8.2.2"
  }
}
EOF

cat > .gitignore << 'EOF'
node_modules/
*/node_modules/
.env
*/.env
!.env.example
dist/
build/
*/dist/
*/build/
*.log
.DS_Store
Thumbs.db
.vscode/
.idea/
client/.vite/
coverage/
EOF

# ---------- Server files ----------
cat > server/package.json << 'EOF'
{
  "name": "attendance-server",
  "version": "1.0.0",
  "type": "commonjs",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js",
    "seed": "node seed/seedData.js"
  },
  "dependencies": {
    "bcryptjs": "^2.4.3",
    "cors": "^2.8.5",
    "dotenv": "^16.4.5",
    "express": "^4.19.2",
    "express-rate-limit": "^7.4.0",
    "express-validator": "^7.2.0",
    "helmet": "^7.1.0",
    "jsonwebtoken": "^9.0.2",
    "mongoose": "^8.5.1",
    "morgan": "^1.10.0"
  },
  "devDependencies": {
    "nodemon": "^3.1.4"
  }
}
EOF

cat > server/.env.example << 'EOF'
PORT=5000
NODE_ENV=development
MONGO_URI=mongodb://localhost:27017/attendance_system
JWT_SECRET=replace_with_a_long_random_secret_string_min_32_chars
JWT_EXPIRE=7d
CLIENT_URL=http://localhost:5173
EOF

cat > server/config/db.js << 'EOF'
const mongoose = require('mongoose');
const connectDB = async () => {
  try {
    const conn = await mongoose.connect(process.env.MONGO_URI);
    console.log(`✅ MongoDB Connected: ${conn.connection.host}`);
  } catch (error) {
    console.error(`❌ MongoDB connection error: ${error.message}`);
    process.exit(1);
  }
};
module.exports = connectDB;
EOF

cat > server/models/User.js << 'EOF'
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const userSchema = new mongoose.Schema(
  {
    email: { type: String, required: [true,'Email is required'], unique: true, lowercase: true, trim: true,
      match: [/^\S+@\S+\.\S+$/, 'Please provide a valid email'] },
    password: { type: String, required: [true,'Password is required'], minlength: 6, select: false },
    role: { type: String, enum: ['admin','student'], default: 'student', required: true },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true, toJSON: { transform: (_d, ret) => { delete ret.password; delete ret.__v; return ret; } } }
);
userSchema.pre('save', async function (next) {
  if (!this.isModified('password')) return next();
  this.password = await bcrypt.hash(this.password, await bcrypt.genSalt(12));
  next();
});
userSchema.methods.comparePassword = function (c) { return bcrypt.compare(c, this.password); };
module.exports = mongoose.model('User', userSchema);
EOF

cat > server/models/Class.js << 'EOF'
const mongoose = require('mongoose');
const classSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    department: { type: String, required: true, trim: true },
    year: { type: String, required: true, enum: ['I','II','III','IV'] },
    semester: { type: Number, required: true, min: 1, max: 12 },
    section: { type: String, required: true, trim: true, uppercase: true },
    academicYear: { type: String, required: true },
    subjects: { type: [String], default: [] },
    status: { type: String, enum: ['active','inactive'], default: 'active' },
  },
  { timestamps: true }
);
classSchema.index({ department: 1, status: 1 });
module.exports = mongoose.model('Class', classSchema);
EOF

cat > server/models/Student.js << 'EOF'
const mongoose = require('mongoose');
const studentSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, unique: true },
    studentId: { type: String, required: true, unique: true, trim: true, uppercase: true },
    name: { type: String, required: true, trim: true },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    phone: { type: String, trim: true },
    department: { type: String, required: true, trim: true },
    classId: { type: mongoose.Schema.Types.ObjectId, ref: 'Class', required: true },
    semester: { type: Number, required: true },
    gender: { type: String, enum: ['Male','Female','Other'], required: true },
    dateOfBirth: { type: Date },
    joiningYear: { type: Number, required: true },
    status: { type: String, enum: ['active','inactive','graduated'], default: 'active' },
  },
  { timestamps: true }
);
studentSchema.index({ name: 'text', studentId: 'text', email: 'text' });
studentSchema.index({ classId: 1, status: 1 });
studentSchema.index({ department: 1, semester: 1 });
module.exports = mongoose.model('Student', studentSchema);
EOF

cat > server/models/Attendance.js << 'EOF'
const mongoose = require('mongoose');
const attendanceSchema = new mongoose.Schema(
  {
    studentId: { type: mongoose.Schema.Types.ObjectId, ref: 'Student', required: true },
    classId:   { type: mongoose.Schema.Types.ObjectId, ref: 'Class',    required: true },
    subject:   { type: String, required: true, trim: true },
    date:      { type: Date,   required: true },
    status:    { type: String, enum: ['present','absent'], required: true },
    markedBy:  { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);
attendanceSchema.index({ studentId: 1, subject: 1, date: 1 }, { unique: true });
attendanceSchema.index({ date: 1, classId: 1, subject: 1 });
attendanceSchema.index({ studentId: 1, date: -1 });
module.exports = mongoose.model('Attendance', attendanceSchema);
EOF

cat > server/utils/AppError.js << 'EOF'
class AppError extends Error {
  constructor(message, statusCode) {
    super(message);
    this.statusCode = statusCode;
    this.status = `${statusCode}`.startsWith('4') ? 'fail' : 'error';
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}
module.exports = AppError;
EOF

cat > server/utils/catchAsync.js << 'EOF'
module.exports = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
EOF

cat > server/utils/apiResponse.js << 'EOF'
exports.success = (res, data, message = 'Success', statusCode = 200) =>
  res.status(statusCode).json({ success: true, message, data });
exports.error = (res, message = 'Error', statusCode = 400) =>
  res.status(statusCode).json({ success: false, message });
EOF

cat > server/utils/attendance.js << 'EOF'
exports.calculatePercentage = (present, total) => {
  if (!total || total === 0) return null;
  return Number(((present / total) * 100).toFixed(2));
};
exports.getAttendanceStatus = (p) => {
  if (p === null) return { label: 'N/A', tone: 'neutral' };
  if (p >= 90) return { label: 'Excellent', tone: 'success' };
  if (p >= 75) return { label: 'Good', tone: 'primary' };
  if (p >= 65) return { label: 'Warning', tone: 'warning' };
  return { label: 'Critical', tone: 'danger' };
};
exports.buildSubjectStats = function (records) {
  const map = new Map();
  for (const r of records) {
    if (!map.has(r.subject)) map.set(r.subject, { subject: r.subject, total: 0, present: 0, absent: 0 });
    const e = map.get(r.subject);
    e.total += 1;
    if (r.status === 'present') e.present += 1; else e.absent += 1;
  }
  return Array.from(map.values()).map((s) => ({ ...s, percentage: this.calculatePercentage(s.present, s.total) }));
};
EOF

cat > server/utils/constants.js << 'EOF'
exports.defaultPassword = 'student123';
exports.ROLES = { ADMIN: 'admin', STUDENT: 'student' };
EOF

cat > server/middleware/auth.js << 'EOF'
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const AppError = require('../utils/AppError');
const catchAsync = require('../utils/catchAsync');

exports.protect = catchAsync(async (req, res, next) => {
  let token;
  if (req.headers.authorization?.startsWith('Bearer ')) token = req.headers.authorization.split(' ')[1];
  if (!token) return next(new AppError('Not authenticated. Please log in.', 401));
  const decoded = jwt.verify(token, process.env.JWT_SECRET);
  const user = await User.findById(decoded.id);
  if (!user || !user.isActive) return next(new AppError('User no longer exists or is inactive.', 401));
  req.user = user;
  next();
});

exports.authorize = (...roles) => (req, _res, next) => {
  if (!roles.includes(req.user.role)) return next(new AppError('You do not have permission to perform this action.', 403));
  next();
};
EOF

cat > server/middleware/error.js << 'EOF'
const AppError = require('../utils/AppError');
const handleCast = (e) => new AppError(`Invalid value for ${e.path}: ${e.value}`, 400);
const handleDup  = (e) => new AppError(`Duplicate value for ${Object.keys(e.keyValue||{})[0]||'field'}.`, 400);
const handleVal  = (e) => new AppError(`Invalid input: ${Object.values(e.errors).map(x=>x.message).join('. ')}`, 400);

module.exports = (err, _req, res, _next) => {
  let error = { ...err }; error.message = err.message; error.statusCode = err.statusCode || 500;
  if (err.name === 'CastError') error = handleCast(err);
  if (err.code === 11000) error = handleDup(err);
  if (err.name === 'ValidationError') error = handleVal(err);
  if (process.env.NODE_ENV === 'production' && error.statusCode === 500) error.message = 'Something went wrong. Please try again later.';
  res.status(error.statusCode).json({ success: false, message: error.message });
};
EOF

cat > server/middleware/validate.js << 'EOF'
const { validationResult } = require('express-validator');
const AppError = require('../utils/AppError');
module.exports = (req, _res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return next(new AppError(errors.array().map(e => e.msg).join('. '), 400));
  next();
};
EOF

cat > server/validators/authValidator.js << 'EOF'
const { body } = require('express-validator');
exports.loginValidator = [
  body('email').isEmail().withMessage('Please provide a valid email').normalizeEmail(),
  body('password').notEmpty().withMessage('Password is required'),
];
exports.registerValidator = [
  body('name').trim().notEmpty().withMessage('Name is required'),
  body('email').isEmail().withMessage('Please provide a valid email').normalizeEmail(),
  body('password').isLength({ min: 6 }).withMessage('Password must be at least 6 characters'),
  body('role').optional().isIn(['admin','student']).withMessage('Invalid role'),
];
EOF

cat > server/validators/studentValidator.js << 'EOF'
const { body } = require('express-validator');
exports.studentValidator = [
  body('name').trim().notEmpty().withMessage('Full name is required'),
  body('email').isEmail().withMessage('Please provide a valid email').normalizeEmail(),
  body('studentId').trim().notEmpty().withMessage('Student ID is required'),
  body('department').trim().notEmpty().withMessage('Department is required'),
  body('classId').isMongoId().withMessage('Valid class is required'),
  body('semester').isInt({ min: 1, max: 12 }).withMessage('Valid semester is required'),
  body('gender').isIn(['Male','Female','Other']).withMessage('Valid gender is required'),
  body('joiningYear').isInt({ min: 2000, max: new Date().getFullYear()+1 }).withMessage('Valid joining year is required'),
  body('phone').optional().isMobilePhone().withMessage('Invalid phone number'),
];
exports.updateStudentValidator = [
  body('name').optional().trim().notEmpty(),
  body('email').optional().isEmail().normalizeEmail(),
  body('semester').optional().isInt({ min: 1, max: 12 }),
  body('gender').optional().isIn(['Male','Female','Other']),
  body('status').optional().isIn(['active','inactive','graduated']),
];
EOF

cat > server/validators/attendanceValidator.js << 'EOF'
const { body } = require('express-validator');
exports.attendanceValidator = [
  body('classId').isMongoId().withMessage('Valid class is required'),
  body('subject').trim().notEmpty().withMessage('Subject is required'),
  body('date').isISO8601().withMessage('Valid date is required'),
  body('records').isArray({ min: 1 }).withMessage('At least one attendance record is required'),
  body('records.*.studentId').isMongoId().withMessage('Valid student ID is required'),
  body('records.*.status').isIn(['present','absent']).withMessage('Status must be present or absent'),
];
EOF

cat > server/services/authService.js << 'EOF'
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const AppError = require('../utils/AppError');
const signToken = (id, role) => jwt.sign({ id, role }, process.env.JWT_SECRET, { expiresIn: process.env.JWT_EXPIRE || '7d' });
exports.login = async ({ email, password }) => {
  const user = await User.findOne({ email, isActive: true }).select('+password');
  if (!user || !(await user.comparePassword(password))) throw new AppError('Invalid email or password', 401);
  return { user, token: signToken(user._id, user.role) };
};
exports.getMe = async (id) => {
  const user = await User.findById(id);
  if (!user) throw new AppError('User not found', 404);
  return user;
};
EOF

cat > server/services/studentService.js << 'EOF'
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
EOF

cat > server/services/classService.js << 'EOF'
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
EOF

cat > server/services/attendanceService.js << 'EOF'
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
EOF

cat > server/services/dashboardService.js << 'EOF'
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
EOF

cat > server/services/reportService.js << 'EOF'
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
EOF

cat > server/controllers/authController.js << 'EOF'
const authService = require('../services/authService');
const User = require('../models/User');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.login = catchAsync(async (req, res) => {
  const { user, token } = await authService.login(req.body);
  apiResponse.success(res, { token, user: { id: user._id, email: user.email, role: user.role } }, 'Logged in successfully');
});
exports.register = catchAsync(async (req, res) => {
  const u = await User.create(req.body);
  apiResponse.success(res, { id: u._id, email: u.email, role: u.role }, 'User created', 201);
});
exports.getMe = catchAsync(async (req, res) => apiResponse.success(res, await authService.getMe(req.user.id)));
EOF

cat > server/controllers/studentController.js << 'EOF'
const studentService = require('../services/studentService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.list = catchAsync(async (req, res) => apiResponse.success(res,
  await studentService.listStudents(req.query, { page: Number(req.query.page)||1, limit: Number(req.query.limit)||20 })));
exports.get = catchAsync(async (req, res) => apiResponse.success(res, await studentService.getStudent(req.params.id)));
exports.create = catchAsync(async (req, res) => apiResponse.success(res, await studentService.createStudent(req.body), 'Student added successfully', 201));
exports.update = catchAsync(async (req, res) => apiResponse.success(res, await studentService.updateStudent(req.params.id, req.body), 'Student updated successfully'));
exports.remove = catchAsync(async (req, res) => { await studentService.deleteStudent(req.params.id); apiResponse.success(res, null, 'Student deleted successfully'); });
EOF

cat > server/controllers/classController.js << 'EOF'
const classService = require('../services/classService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.list   = catchAsync(async (req, res) => apiResponse.success(res, await classService.listClasses(req.query)));
exports.get    = catchAsync(async (req, res) => apiResponse.success(res, await classService.getClass(req.params.id)));
exports.create = catchAsync(async (req, res) => apiResponse.success(res, await classService.createClass(req.body), 'Class created successfully', 201));
exports.update = catchAsync(async (req, res) => apiResponse.success(res, await classService.updateClass(req.params.id, req.body), 'Class updated successfully'));
exports.remove = catchAsync(async (req, res) => { await classService.deleteClass(req.params.id); apiResponse.success(res, null, 'Class deleted successfully'); });
EOF

cat > server/controllers/attendanceController.js << 'EOF'
const attendanceService = require('../services/attendanceService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.getForMarking = catchAsync(async (req, res) => apiResponse.success(res, await attendanceService.getStudentsForMarking(req.query.classId)));
exports.list = catchAsync(async (req, res) => apiResponse.success(res,
  await attendanceService.getAttendance(req.query, { page: Number(req.query.page)||1, limit: Number(req.query.limit)||50 })));
exports.create = catchAsync(async (req, res) => apiResponse.success(res,
  await attendanceService.markAttendance({ ...req.body, markedBy: req.user.id }), 'Attendance saved successfully', 201));
EOF

cat > server/controllers/dashboardController.js << 'EOF'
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
EOF

cat > server/controllers/reportController.js << 'EOF'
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
EOF

cat > server/routes/authRoutes.js << 'EOF'
const router = require('express').Router();
const { login, register, getMe } = require('../controllers/authController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { loginValidator, registerValidator } = require('../validators/authValidator');

router.post('/login', loginValidator, validate, login);
router.post('/register', protect, authorize('admin'), registerValidator, validate, register);
router.get('/me', protect, getMe);
module.exports = router;
EOF

cat > server/routes/studentRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/studentController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { studentValidator, updateStudentValidator } = require('../validators/studentValidator');

router.get('/', protect, authorize('admin'), c.list);
router.get('/:id', protect, c.get);
router.post('/', protect, authorize('admin'), studentValidator, validate, c.create);
router.put('/:id', protect, authorize('admin'), updateStudentValidator, validate, c.update);
router.delete('/:id', protect, authorize('admin'), c.remove);
module.exports = router;
EOF

cat > server/routes/classRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/classController');
const { protect, authorize } = require('../middleware/auth');

router.get('/', protect, c.list);
router.get('/:id', protect, c.get);
router.post('/', protect, authorize('admin'), c.create);
router.put('/:id', protect, authorize('admin'), c.update);
router.delete('/:id', protect, authorize('admin'), c.remove);
module.exports = router;
EOF

cat > server/routes/attendanceRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/attendanceController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { attendanceValidator } = require('../validators/attendanceValidator');

router.get('/', protect, c.list);
router.get('/mark', protect, authorize('admin'), c.getForMarking);
router.post('/', protect, authorize('admin'), attendanceValidator, validate, c.create);
module.exports = router;
EOF

cat > server/routes/reportRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/reportController');
const { protect, authorize } = require('../middleware/auth');

router.get('/daily', protect, authorize('admin'), c.daily);
router.get('/monthly', protect, authorize('admin'), c.monthly);
router.get('/student/:id', protect, c.student);
module.exports = router;
EOF

cat > server/routes/dashboardRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/dashboardController');
const { protect } = require('../middleware/auth');

router.get('/admin', protect, c.admin);
router.get('/student', protect, c.student);
module.exports = router;
EOF

cat > server/app.js << 'EOF'
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const errorHandler = require('./middleware/error');

const app = express();
app.use(helmet());
app.use(cors({ origin: process.env.CLIENT_URL, credentials: true }));
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));
if (process.env.NODE_ENV === 'development') app.use(morgan('dev'));

const authLimiter = rateLimit({ windowMs: 15*60*1000, max: 30, message: { success:false, message:'Too many requests.' } });

app.use('/api/auth', authLimiter, require('./routes/authRoutes'));
app.use('/api/students', require('./routes/studentRoutes'));
app.use('/api/classes', require('./routes/classRoutes'));
app.use('/api/attendance', require('./routes/attendanceRoutes'));
app.use('/api/reports', require('./routes/reportRoutes'));
app.use('/api/dashboard', require('./routes/dashboardRoutes'));

app.get('/api/health', (_q,r) => r.json({ success:true, message:'OK' }));
app.use('/api', (_q,r) => r.status(404).json({ success:false, message:'Endpoint not found' }));
app.use(errorHandler);

module.exports = app;
EOF

cat > server/server.js << 'EOF'
require('dotenv').config();
const app = require('./app');
const connectDB = require('./config/db');
const PORT = process.env.PORT || 5000;
(async () => { await connectDB(); app.listen(PORT, () => console.log(`🚀 Server on ${PORT} (${process.env.NODE_ENV})`)); })();
EOF

cat > server/seed/seedData.js << 'EOF'
require('dotenv').config();
const connectDB = require('../config/db');
const User = require('../models/User');
const Class = require('../models/Class');
const Student = require('../models/Student');
const Attendance = require('../models/Attendance');
const { defaultPassword } = require('../utils/constants');

(async () => {
  await connectDB();
  await Promise.all([User.deleteMany({}), Class.deleteMany({}), Student.deleteMany({}), Attendance.deleteMany({})]);
  console.log('🗑️  Cleared');

  const admin = await User.create({ email: 'admin@example.com', password: 'admin123', role: 'admin' });

  const cseA = await Class.create({ name:'CSE - A', department:'Computer Science and Engineering', year:'III', semester:5, section:'A', academicYear:'2025-2026',
    subjects:['Data Structures','Operating Systems','Database Management','Computer Networks'] });
  const cseB = await Class.create({ name:'CSE - B', department:'Computer Science and Engineering', year:'II', semester:3, section:'B', academicYear:'2025-2026',
    subjects:['Mathematics','Digital Electronics','Programming in C'] });

  const seed = [
    ['CSE001','Aarav Sharma','aarav@example.com',cseA,5,'Male',2023],['CSE002','Diya Patel','diya@example.com',cseA,5,'Female',2023],
    ['CSE003','Vihaan Kumar','vihaan@example.com',cseA,5,'Male',2023],['CSE004','Ananya Singh','ananya@example.com',cseA,5,'Female',2023],
    ['CSE005','Reyansh Gupta','reyansh@example.com',cseA,5,'Male',2023],['CSE006','Ishaan Verma','ishaan@example.com',cseA,5,'Male',2023],
    ['CSE007','Saanvi Reddy','saanvi@example.com',cseA,5,'Female',2023],['CSE008','Arjun Mehta','arjun@example.com',cseA,5,'Male',2023],
    ['CSE009','Myra Joshi','myra@example.com',cseB,3,'Female',2024],['CSE010','Krish Iyer','krish@example.com',cseB,3,'Male',2024],
    ['CSE011','Aadhya Nair','aadhya@example.com',cseB,3,'Female',2024],['CSE012','Aryan Khan','aryan@example.com',cseB,3,'Male',2024],
  ];

  const students = [];
  for (const [sid,name,email,cls,sem,gender,year] of seed) {
    const u = await User.create({ email, password: defaultPassword, role: 'student' });
    students.push(await Student.create({ studentId:sid, name, email, department:cls.department, classId:cls._id, semester:sem, gender, joiningYear:year, userId:u._id }));
  }

  const today = new Date(); today.setHours(0,0,0,0);
  const recs = [];
  for (let d=0; d<30; d++) {
    const date = new Date(today); date.setDate(today.getDate()-d);
    if (date.getDay()===0 || date.getDay()===6) continue;
    for (const sub of cseA.subjects) for (const s of students) {
      if (s.classId.toString() !== cseA._id.toString()) continue;
      const r = (s.studentId.charCodeAt(s.studentId.length-1)+d) % 10;
      recs.push({ studentId: s._id, classId: cseA._id, subject: sub, date, status: r<1?'absent':'present', markedBy: admin._id });
    }
  }
  await Attendance.insertMany(recs);

  console.log('✅ Seed done');
  console.log('   Admin: admin@example.com / admin123');
  console.log(`   Students: ${seed.length} (password: ${defaultPassword})`);
  process.exit(0);
})().catch(e => { console.error('❌', e); process.exit(1); });
EOF

# ---------- Client files ----------
cat > client/package.json << 'EOF'
{
  "name": "attendance-client",
  "private": true,
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "axios": "^1.7.2",
    "chart.js": "^4.4.3",
    "date-fns": "^3.6.0",
    "react": "^18.3.1",
    "react-chartjs-2": "^5.2.0",
    "react-dom": "^18.3.1",
    "react-hook-form": "^7.52.1",
    "react-hot-toast": "^2.4.1",
    "react-icons": "^5.2.1",
    "react-router-dom": "^6.25.1"
  },
  "devDependencies": {
    "@types/react": "^18.3.3",
    "@vitejs/plugin-react": "^4.3.1",
    "autoprefixer": "^10.4.19",
    "postcss": "^8.4.39",
    "tailwindcss": "^3.4.6",
    "vite": "^5.3.3"
  }
}
EOF

cat > client/vite.config.js << 'EOF'
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'path';
export default defineConfig({
  plugins: [react()],
  resolve: { alias: { '@': path.resolve(__dirname, './src') } },
  server: { port: 5173, proxy: { '/api': { target: 'http://localhost:5000', changeOrigin: true } } },
});
EOF

cat > client/tailwind.config.js << 'EOF'
export default {
  content: ['./index.html', './src/**/*.{js,jsx}'],
  theme: {
    extend: {
      colors: {
        primary:   { 50:'#EFF6FF', 100:'#DBEAFE', 500:'#3B82F6', 600:'#2563EB', 700:'#1D4ED8' },
        success:   { 50:'#F0FDF4', 500:'#16A34A', 600:'#15803D' },
        warning:   { 50:'#FFFBEB', 500:'#F59E0B', 600:'#D97706' },
        danger:    { 50:'#FEF2F2', 500:'#DC2626', 600:'#B91C1C' },
        ink:       { 900:'#0F172A', 700:'#334155', 500:'#64748B', 300:'#CBD5E1' },
        surface:   { DEFAULT:'#FFFFFF', muted:'#F8FAFC' },
        border:    { DEFAULT:'#E2E8F0' },
      },
      borderRadius: { sm:'6px', md:'8px', lg:'12px', xl:'16px' },
      fontFamily: { sans:['Inter','system-ui','sans-serif'] },
      boxShadow: { card:'0 1px 2px 0 rgba(15,23,42,0.04), 0 1px 3px 0 rgba(15,23,42,0.06)' },
    },
  },
  plugins: [],
};
EOF

cat > client/postcss.config.js << 'EOF'
export default { plugins: { tailwindcss: {}, autoprefixer: {} } };
EOF

cat > client/index.html << 'EOF'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Attendify — Student Attendance System</title>
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet" />
  </head>
  <body class="bg-surface-muted text-ink-900 antialiased">
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
EOF

cat > client/src/index.css << 'EOF'
@tailwind base; @tailwind components; @tailwind utilities;
@layer base {
  html { font-family: 'Inter', system-ui, sans-serif; }
  body { @apply bg-surface-muted text-ink-900; }
  *, *::before, *::after { @apply border-border; }
  :focus-visible { @apply outline-none ring-2 ring-primary-500 ring-offset-2 ring-offset-white; }
}
@layer components {
  .card { @apply bg-surface rounded-lg border border-border shadow-card; }
  .input { @apply w-full rounded-md border border-border bg-surface px-3 py-2 text-sm text-ink-900 placeholder:text-ink-500 focus:border-primary-500 focus:ring-1 focus:ring-primary-500; }
  .label { @apply mb-1.5 block text-sm font-medium text-ink-700; }
  .btn  { @apply inline-flex items-center justify-center gap-2 rounded-md px-4 py-2 text-sm font-medium transition disabled:cursor-not-allowed disabled:opacity-50; }
  .btn-primary   { @apply btn bg-primary-600 text-white hover:bg-primary-700; }
  .btn-secondary { @apply btn border border-border bg-surface text-ink-700 hover:bg-surface-muted; }
  .btn-danger    { @apply btn bg-danger-500 text-white hover:bg-danger-600; }
}
EOF

cat > client/src/main.jsx << 'EOF'
import React from 'react';
import ReactDOM from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { Toaster } from 'react-hot-toast';
import App from './App.jsx';
import { AuthProvider } from './context/AuthContext.jsx';
import './index.css';
ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <BrowserRouter>
      <AuthProvider>
        <App />
        <Toaster position="top-right" toastOptions={{ duration: 3500 }} />
      </AuthProvider>
    </BrowserRouter>
  </React.StrictMode>
);
EOF

cat > client/src/App.jsx << 'EOF'
import AppRoutes from './routes/AppRoutes.jsx';
export default function App() { return <AppRoutes />; }
EOF

cat > client/src/services/api.js << 'EOF'
import axios from 'axios';
import toast from 'react-hot-toast';
const api = axios.create({ baseURL: '/api', headers: { 'Content-Type': 'application/json' } });
api.interceptors.request.use((c) => { const t = localStorage.getItem('token'); if (t) c.headers.Authorization = `Bearer ${t}`; return c; });
api.interceptors.response.use((r) => r, (e) => {
  const s = e.response?.status, m = e.response?.data?.message || 'Something went wrong';
  if (s === 401 && !window.location.pathname.startsWith('/login')) { localStorage.clear(); window.location.href = '/login'; }
  else if (s >= 500) toast.error('Server error. Please try again later.');
  else if (m && s !== 404) toast.error(m);
  return Promise.reject(e);
});
export default api;
EOF

cat > client/src/services/authService.js << 'EOF'
import api from './api';
export const authService = {
  login: (c) => api.post('/auth/login', c).then(r => r.data.data),
  me: () => api.get('/auth/me').then(r => r.data.data),
};
EOF

cat > client/src/services/studentService.js << 'EOF'
import api from './api';
export const studentService = {
  list: (p) => api.get('/students', { params: p }).then(r => r.data.data),
  get: (id) => api.get(`/students/${id}`).then(r => r.data.data),
  create: (p) => api.post('/students', p).then(r => r.data.data),
  update: (id, p) => api.put(`/students/${id}`, p).then(r => r.data.data),
  remove: (id) => api.delete(`/students/${id}`).then(r => r.data.data),
};
EOF

cat > client/src/services/classService.js << 'EOF'
import api from './api';
export const classService = {
  list: () => api.get('/classes').then(r => r.data.data),
  create: (p) => api.post('/classes', p).then(r => r.data.data),
  update: (id, p) => api.put(`/classes/${id}`, p).then(r => r.data.data),
  remove: (id) => api.delete(`/classes/${id}`).then(r => r.data.data),
};
EOF

cat > client/src/services/attendanceService.js << 'EOF'
import api from './api';
export const attendanceService = {
  list: (p) => api.get('/attendance', { params: p }).then(r => r.data.data),
  getForMarking: (classId) => api.get('/attendance/mark', { params: { classId } }).then(r => r.data.data),
  mark: (p) => api.post('/attendance', p).then(r => r.data.data),
};
EOF

cat > client/src/services/reportService.js << 'EOF'
import api from './api';
export const reportService = {
  daily: (p) => api.get('/reports/daily', { params: p }).then(r => r.data.data),
  monthly: (p) => api.get('/reports/monthly', { params: p }).then(r => r.data.data),
  student: (id) => api.get(`/reports/student/${id}`).then(r => r.data.data),
};
EOF

cat > client/src/services/dashboardService.js << 'EOF'
import api from './api';
export const dashboardService = {
  admin: () => api.get('/dashboard/admin').then(r => r.data.data),
  student: () => api.get('/dashboard/student').then(r => r.data.data),
};
EOF

cat > client/src/context/AuthContext.jsx << 'EOF'
import { createContext, useContext, useEffect, useState, useCallback } from 'react';
import { authService } from '../services/authService';
const Ctx = createContext(null);
export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => { try { return JSON.parse(localStorage.getItem('user')); } catch { return null; } });
  const [token, setToken] = useState(localStorage.getItem('token'));
  const [loading, setLoading] = useState(!!token);
  useEffect(() => {
    let c = false;
    (async () => {
      if (!token) { setLoading(false); return; }
      try { const me = await authService.me(); if (!c) { const s = { id: me._id, email: me.email, role: me.role }; setUser(s); localStorage.setItem('user', JSON.stringify(s)); } }
      catch { if (!c) logout(); }
      finally { if (!c) setLoading(false); }
    })();
    return () => { c = true; };
  }, [token]);
  const login = useCallback(async (creds) => {
    const { user: u, token: t } = await authService.login(creds);
    localStorage.setItem('token', t); localStorage.setItem('user', JSON.stringify(u)); setToken(t); setUser(u);
    return u;
  }, []);
  const logout = useCallback(() => { localStorage.clear(); setToken(null); setUser(null); }, []);
  return <Ctx.Provider value={{ user, token, login, logout, loading }}>{children}</Ctx.Provider>;
}
export const useAuth = () => { const c = useContext(Ctx); if (!c) throw new Error('useAuth outside AuthProvider'); return c; };
EOF

cat > client/src/hooks/useDebounce.js << 'EOF'
import { useEffect, useState } from 'react';
export function useDebounce(value, delay = 400) {
  const [d, setD] = useState(value);
  useEffect(() => { const id = setTimeout(() => setD(value), delay); return () => clearTimeout(id); }, [value, delay]);
  return d;
}
EOF

cat > client/src/hooks/useApi.js << 'EOF'
import { useEffect, useState, useCallback } from 'react';
export function useApi(fetcher, deps = []) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const run = useCallback(async () => {
    setLoading(true); setError(null);
    try { setData(await fetcher()); } catch (e) { setError(e.response?.data?.message || e.message || 'Request failed'); }
    finally { setLoading(false); }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  useEffect(() => { run(); }, [run]);
  return { data, loading, error, refetch: run, setData };
}
EOF

cat > client/src/utils/clsx.js << 'EOF'
export default function clsx(...a) { return a.flat().filter(Boolean).join(' '); }
EOF

cat > client/src/utils/format.js << 'EOF'
import { format, formatDistanceToNow, parseISO } from 'date-fns';
export const formatDate = (d, f='MMM dd, yyyy') => d ? format(typeof d==='string' ? parseISO(d) : d, f) : '—';
export const formatDateTime = (d) => d ? format(typeof d==='string' ? parseISO(d) : d, 'MMM dd, yyyy · h:mm a') : '—';
export const timeAgo = (d) => d ? formatDistanceToNow(typeof d==='string' ? parseISO(d) : d, { addSuffix: true }) : '—';
export const greeting = () => { const h = new Date().getHours(); return h<12 ? 'Good morning' : h<17 ? 'Good afternoon' : 'Good evening'; };
EOF

cat > client/src/utils/attendance.js << 'EOF'
export const formatPercent = (p) => (p === null || p === undefined ? 'N/A' : `${p}%`);
export const getAttendanceTone = (p) => {
  if (p === null || p === undefined) return { label: 'N/A', tone: 'neutral' };
  if (p >= 90) return { label: 'Excellent', tone: 'success' };
  if (p >= 75) return { label: 'Good', tone: 'primary' };
  if (p >= 65) return { label: 'Warning', tone: 'warning' };
  return { label: 'Critical', tone: 'danger' };
};
EOF

# ---------- Common components ----------
cat > client/src/components/common/Button.jsx << 'EOF'
import clsx from '../../utils/clsx';
const V = { primary:'bg-primary-600 text-white hover:bg-primary-700', secondary:'border border-border bg-surface text-ink-700 hover:bg-surface-muted', danger:'bg-danger-500 text-white hover:bg-danger-600', ghost:'text-ink-700 hover:bg-surface-muted' };
const S = { sm:'px-3 py-1.5 text-sm', md:'px-4 py-2 text-sm', lg:'px-5 py-2.5 text-base' };
export default function Button({ children, variant='primary', size='md', className, loading, disabled, type='button', ...rest }) {
  return (
    <button type={type} disabled={disabled||loading} className={clsx('inline-flex items-center justify-center gap-2 rounded-md font-medium transition', V[variant], S[size], className)} {...rest}>
      {loading && <span className="h-4 w-4 animate-spin rounded-full border-2 border-white/30 border-t-white" />}
      {children}
    </button>
  );
}
EOF

cat > client/src/components/common/Input.jsx << 'EOF'
import { forwardRef } from 'react';
import clsx from '../../utils/clsx';
const Input = forwardRef(function Input({ label, error, hint, className, id, ...rest }, ref) {
  const i = id || `i-${Math.random().toString(36).slice(2,9)}`;
  return (
    <div className="w-full">
      {label && <label htmlFor={i} className="label">{label}</label>}
      <input ref={ref} id={i} className={clsx('input', error && 'border-danger-500', className)} aria-invalid={!!error} {...rest} />
      {error ? <p className="mt-1 text-xs text-danger-500">{error}</p> : hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
    </div>
  );
});
export default Input;
EOF

cat > client/src/components/common/Select.jsx << 'EOF'
import { forwardRef } from 'react';
import clsx from '../../utils/clsx';
const Select = forwardRef(function Select({ label, error, options=[], className, id, placeholder, ...rest }, ref) {
  const i = id || `s-${Math.random().toString(36).slice(2,9)}`;
  return (
    <div className="w-full">
      {label && <label htmlFor={i} className="label">{label}</label>}
      <select ref={ref} id={i} className={clsx('input', error && 'border-danger-500', className)} {...rest}>
        {placeholder && <option value="">{placeholder}</option>}
        {options.map((o) => typeof o==='string' ? <option key={o} value={o}>{o}</option> : <option key={o.value} value={o.value}>{o.label}</option>)}
      </select>
      {error && <p className="mt-1 text-xs text-danger-500">{error}</p>}
    </div>
  );
});
export default Select;
EOF

cat > client/src/components/common/Modal.jsx << 'EOF'
import { useEffect } from 'react';
import { FiX } from 'react-icons/fi';
const S = { sm:'max-w-sm', md:'max-w-lg', lg:'max-w-2xl', xl:'max-w-4xl' };
export default function Modal({ open, onClose, title, children, size='md' }) {
  useEffect(() => { if (!open) return; const p = document.body.style.overflow; document.body.style.overflow = 'hidden'; return () => { document.body.style.overflow = p; }; }, [open]);
  useEffect(() => { if (!open) return; const k = (e) => e.key==='Escape' && onClose(); window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k); }, [open, onClose]);
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-ink-900/50 backdrop-blur-sm" onClick={onClose} aria-hidden="true" />
      <div role="dialog" aria-modal="true" aria-labelledby="modal-title" className={`relative w-full ${S[size]} rounded-lg bg-surface shadow-xl`}>
        <div className="flex items-center justify-between border-b border-border px-5 py-3">
          <h2 id="modal-title" className="text-base font-semibold text-ink-900">{title}</h2>
          <button onClick={onClose} className="rounded-md p-1 text-ink-500 hover:bg-surface-muted" aria-label="Close"><FiX size={18} /></button>
        </div>
        <div className="max-h-[70vh] overflow-y-auto p-5">{children}</div>
      </div>
    </div>
  );
}
EOF

cat > client/src/components/common/ConfirmDialog.jsx << 'EOF'
import Modal from './Modal';
import Button from './Button';
export default function ConfirmDialog({ open, onClose, onConfirm, title='Are you sure?', message, confirmText='Confirm', variant='danger', loading }) {
  return (
    <Modal open={open} onClose={onClose} title={title} size="sm">
      <p className="text-sm text-ink-700">{message}</p>
      <div className="mt-5 flex justify-end gap-2">
        <Button variant="secondary" onClick={onClose} disabled={loading}>Cancel</Button>
        <Button variant={variant} onClick={onConfirm} loading={loading}>{confirmText}</Button>
      </div>
    </Modal>
  );
}
EOF

cat > client/src/components/common/Badge.jsx << 'EOF'
import clsx from '../../utils/clsx';
const T = { success:'bg-success-50 text-success-600', warning:'bg-warning-50 text-warning-600', danger:'bg-danger-50 text-danger-500', primary:'bg-primary-50 text-primary-600', neutral:'bg-surface-muted text-ink-700' };
export default function Badge({ children, tone='neutral', className, icon: Icon }) {
  return <span className={clsx('inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-medium', T[tone], className)}>{Icon && <Icon size={12} />}{children}</span>;
}
EOF

cat > client/src/components/common/Card.jsx << 'EOF'
import clsx from '../../utils/clsx';
export default function Card({ children, className, title, action }) {
  return (
    <div className={clsx('card', className)}>
      {(title || action) && <div className="flex items-center justify-between border-b border-border px-5 py-3">{title && <h3 className="text-sm font-semibold text-ink-900">{title}</h3>}{action}</div>}
      <div className="p-5">{children}</div>
    </div>
  );
}
EOF

cat > client/src/components/common/StatCard.jsx << 'EOF'
import clsx from '../../utils/clsx';
const T = { primary:'bg-primary-50 text-primary-600', success:'bg-success-50 text-success-600', warning:'bg-warning-50 text-warning-600', danger:'bg-danger-50 text-danger-500', neutral:'bg-surface-muted text-ink-700' };
export default function StatCard({ label, value, icon: Icon, tone='primary', hint }) {
  return (
    <div className="card p-5">
      <div className="flex items-start justify-between">
        <div>
          <p className="text-xs font-medium uppercase tracking-wide text-ink-500">{label}</p>
          <p className="mt-2 text-2xl font-semibold text-ink-900">{value}</p>
          {hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
        </div>
        {Icon && <div className={clsx('rounded-md p-2', T[tone])}><Icon size={20} /></div>}
      </div>
    </div>
  );
}
EOF

cat > client/src/components/common/LoadingSpinner.jsx << 'EOF'
import clsx from '../../utils/clsx';
export default function LoadingSpinner({ className, label }) {
  return <div className={clsx('flex items-center justify-center gap-2 py-10 text-ink-500', className)} role="status"><span className="h-5 w-5 animate-spin rounded-full border-2 border-ink-300 border-t-primary-600" />{label && <span className="text-sm">{label}</span>}</div>;
}
EOF

cat > client/src/components/common/EmptyState.jsx << 'EOF'
export default function EmptyState({ icon: Icon, title, description, action }) {
  return (
    <div className="flex flex-col items-center justify-center py-12 text-center">
      {Icon && <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-full bg-surface-muted text-ink-500"><Icon size={24} /></div>}
      <h3 className="text-sm font-semibold text-ink-900">{title}</h3>
      {description && <p className="mt-1 max-w-sm text-sm text-ink-500">{description}</p>}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
EOF

cat > client/src/components/common/ErrorState.jsx << 'EOF'
import Button from './Button';
import { FiAlertCircle } from 'react-icons/fi';
export default function ErrorState({ message='Unable to load data. Please try again.', onRetry }) {
  return (
    <div className="flex flex-col items-center justify-center py-12 text-center">
      <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-full bg-danger-50 text-danger-500"><FiAlertCircle size={24} /></div>
      <p className="text-sm text-ink-700">{message}</p>
      {onRetry && <Button variant="secondary" size="sm" className="mt-4" onClick={onRetry}>Try again</Button>}
    </div>
  );
}
EOF

cat > client/src/components/common/Pagination.jsx << 'EOF'
import { FiChevronLeft, FiChevronRight } from 'react-icons/fi';
import Button from './Button';
export default function Pagination({ page, pages, onChange }) {
  if (!pages || pages <= 1) return null;
  return (
    <div className="flex items-center justify-between border-t border-border px-4 py-3 text-sm">
      <p className="text-ink-500">Page <span className="font-medium text-ink-900">{page}</span> of {pages}</p>
      <div className="flex gap-2">
        <Button variant="secondary" size="sm" disabled={page<=1} onClick={() => onChange(page-1)}><FiChevronLeft size={14}/> Previous</Button>
        <Button variant="secondary" size="sm" disabled={page>=pages} onClick={() => onChange(page+1)}>Next <FiChevronRight size={14}/></Button>
      </div>
    </div>
  );
}
EOF

cat > client/src/components/common/Table.jsx << 'EOF'
import clsx from '../../utils/clsx';
export default function Table({ columns, rows, loading, empty, rowKey='id' }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm">
        <thead className="bg-surface-muted text-left text-xs font-medium uppercase tracking-wide text-ink-500">
          <tr>{columns.map((c) => <th key={c.key} className={clsx('whitespace-nowrap px-4 py-3', c.className)}>{c.label}</th>)}</tr>
        </thead>
        <tbody className="divide-y divide-border">
          {loading ? <tr><td colSpan={columns.length} className="py-12 text-center text-ink-500">Loading…</td></tr>
          : rows.length === 0 ? <tr><td colSpan={columns.length} className="py-12 text-center text-ink-500">{empty || 'No records found'}</td></tr>
          : rows.map((row) => (
            <tr key={row[rowKey]} className="hover:bg-surface-muted/50">
              {columns.map((c) => <td key={c.key} className={clsx('whitespace-nowrap px-4 py-3 text-ink-700', c.cellClassName)}>{c.render ? c.render(row) : row[c.key]}</td>)}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
EOF

# ---------- Layout components ----------
cat > client/src/components/layout/Sidebar.jsx << 'EOF'
import { NavLink, useNavigate } from 'react-router-dom';
import { FiGrid, FiClipboard, FiUsers, FiBookOpen, FiPieChart, FiUser, FiLogOut } from 'react-icons/fi';
import { useAuth } from '../../context/AuthContext';
import clsx from '../../utils/clsx';

const items = {
  admin: [
    { to: '/admin',            label: 'Dashboard',  icon: FiGrid,      end: true },
    { to: '/admin/attendance', label: 'Attendance', icon: FiClipboard, end: false },
    { to: '/admin/students',   label: 'Students',   icon: FiUsers,     end: false },
    { to: '/admin/classes',    label: 'Classes',    icon: FiBookOpen,  end: false },
    { to: '/admin/reports',    label: 'Reports',    icon: FiPieChart,  end: false },
    { to: '/admin/profile',    label: 'Profile',    icon: FiUser,      end: false },
  ],
  student: [
    { to: '/student',          label: 'Dashboard',  icon: FiGrid,      end: true },
    { to: '/student/history',  label: 'History',    icon: FiClipboard, end: false },
    { to: '/student/profile',  label: 'Profile',    icon: FiUser,      end: false },
  ],
};

export default function Sidebar({ onNavigate }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const links = items[user?.role] || [];
  const out = () => { logout(); navigate('/login'); };
  return (
    <div className="flex h-full flex-col">
      <div className="flex h-16 items-center border-b border-border px-5">
        <div className="flex items-center gap-2">
          <div className="flex h-8 w-8 items-center justify-center rounded-md bg-primary-600 text-sm font-bold text-white">A</div>
          <span className="text-base font-semibold text-ink-900">Attendify</span>
        </div>
      </div>
      <nav className="flex-1 space-y-1 p-3">
        {links.map((l) => (
          <NavLink key={l.to} to={l.to} end={l.end} onClick={onNavigate}
            className={({ isActive }) => clsx('flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition', isActive ? 'bg-primary-50 text-primary-600' : 'text-ink-700 hover:bg-surface-muted')}>
            <l.icon size={18} />{l.label}
          </NavLink>
        ))}
      </nav>
      <div className="border-t border-border p-3">
        <div className="mb-2 rounded-md p-2">
          <p className="truncate text-sm font-medium text-ink-900">{user?.email}</p>
          <p className="text-xs capitalize text-ink-500">{user?.role}</p>
        </div>
        <button onClick={out} className="flex w-full items-center gap-3 rounded-md px-3 py-2 text-sm font-medium text-ink-700 hover:bg-surface-muted"><FiLogOut size={18}/> Logout</button>
      </div>
    </div>
  );
}
EOF

cat > client/src/components/layout/Topbar.jsx << 'EOF'
import { useLocation } from 'react-router-dom';
import { FiMenu, FiBell } from 'react-icons/fi';
import { useAuth } from '../../context/AuthContext';
const T = {
  '/admin':'Dashboard','/admin/attendance':'Attendance','/admin/students':'Students','/admin/classes':'Classes','/admin/reports':'Reports','/admin/profile':'Profile','/admin/attendance/records':'Records',
  '/student':'Dashboard','/student/history':'Attendance History','/student/profile':'Profile',
};
export default function Topbar({ onMenuClick }) {
  const { user } = useAuth();
  const { pathname } = useLocation();
  const title = T[pathname] || 'Dashboard';
  return (
    <header className="sticky top-0 z-30 flex h-16 items-center justify-between border-b border-border bg-surface px-4 md:px-6">
      <div className="flex items-center gap-3">
        <button onClick={onMenuClick} className="rounded-md p-2 text-ink-700 hover:bg-surface-muted lg:hidden" aria-label="Open menu"><FiMenu size={20} /></button>
        <div><p className="text-xs text-ink-500">Welcome back</p><h1 className="text-base font-semibold text-ink-900">{title}</h1></div>
      </div>
      <div className="flex items-center gap-2">
        <button className="rounded-md p-2 text-ink-700 hover:bg-surface-muted" aria-label="Notifications"><FiBell size={18} /></button>
        <div className="flex h-9 w-9 items-center justify-center rounded-full bg-primary-50 text-sm font-semibold text-primary-600">{user?.email?.[0]?.toUpperCase() || 'U'}</div>
      </div>
    </header>
  );
}
EOF

cat > client/src/components/layout/MobileDrawer.jsx << 'EOF'
import { useEffect } from 'react';
import Sidebar from './Sidebar';
export default function MobileDrawer({ open, onClose }) {
  useEffect(() => { const k = (e) => e.key==='Escape' && onClose(); if (open) window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k); }, [open, onClose]);
  return (
    <div className={`fixed inset-0 z-40 lg:hidden ${open ? '' : 'pointer-events-none'}`} aria-hidden={!open}>
      <div className={`absolute inset-0 bg-ink-900/50 transition-opacity ${open ? 'opacity-100' : 'opacity-0'}`} onClick={onClose} />
      <aside className={`absolute inset-y-0 left-0 w-72 max-w-[85vw] bg-surface shadow-xl transition-transform ${open ? 'translate-x-0' : '-translate-x-full'}`}>
        <Sidebar onNavigate={onClose} />
      </aside>
    </div>
  );
}
EOF

cat > client/src/layouts/DashboardLayout.jsx << 'EOF'
import { useState } from 'react';
import { Outlet } from 'react-router-dom';
import Sidebar from '../components/layout/Sidebar';
import Topbar from '../components/layout/Topbar';
import MobileDrawer from '../components/layout/MobileDrawer';
export default function DashboardLayout() {
  const [open, setOpen] = useState(false);
  return (
    <div className="flex h-screen overflow-hidden bg-surface-muted">
      <aside className="hidden w-64 shrink-0 border-r border-border bg-surface lg:block"><Sidebar /></aside>
      <MobileDrawer open={open} onClose={() => setOpen(false)} />
      <div className="flex flex-1 flex-col overflow-hidden">
        <Topbar onMenuClick={() => setOpen(true)} />
        <main className="flex-1 overflow-y-auto p-4 md:p-6"><div className="mx-auto max-w-7xl"><Outlet /></div></main>
      </div>
    </div>
  );
}
EOF

cat > client/src/layouts/AuthLayout.jsx << 'EOF'
import { Outlet, Link } from 'react-router-dom';
export default function AuthLayout() {
  return (
    <div className="flex min-h-screen items-center justify-center bg-surface-muted p-4">
      <div className="w-full max-w-md">
        <Link to="/" className="mb-8 flex items-center justify-center gap-2">
          <div className="flex h-10 w-10 items-center justify-center rounded-md bg-primary-600 text-base font-bold text-white">A</div>
          <span className="text-xl font-semibold text-ink-900">Attendify</span>
        </Link>
        <div className="card p-6 sm:p-8"><Outlet /></div>
      </div>
    </div>
  );
}
EOF

# ---------- Routes ----------
cat > client/src/routes/ProtectedRoute.jsx << 'EOF'
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import LoadingSpinner from '../components/common/LoadingSpinner';
export default function ProtectedRoute({ children, role }) {
  const { user, loading } = useAuth();
  const loc = useLocation();
  if (loading) return <div className="flex h-screen items-center justify-center"><LoadingSpinner /></div>;
  if (!user) return <Navigate to="/login" state={{ from: loc }} replace />;
  if (role && user.role !== role) return <Navigate to={user.role==='admin' ? '/admin' : '/student'} replace />;
  return children;
}
EOF

# Because of the large page components, we'll write them to file directly.
# (For brevity in this single script the pages are stored as one large file
# that exports all of them — AppRoutes will lazy-load via a single chunk.)
# To keep the structure exactly as the spec, write each page to its own file.

# Reuse a helper to write multi-line file content from a delimiter
write_file() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat > "$path"
}

write_file client/src/routes/AppRoutes.jsx << 'EOF'
import { Routes, Route, Navigate } from 'react-router-dom';
import { lazy, Suspense } from 'react';
import { useAuth } from '../context/AuthContext';
import AuthLayout from '../layouts/AuthLayout';
import DashboardLayout from '../layouts/DashboardLayout';
import ProtectedRoute from './ProtectedRoute';
import LoadingSpinner from '../components/common/LoadingSpinner';

const Login = lazy(() => import('../pages/Login.jsx'));
const AdminDashboard = lazy(() => import('../pages/admin/AdminDashboard.jsx'));
const StudentManagement = lazy(() => import('../pages/admin/StudentManagement.jsx'));
const ClassManagement = lazy(() => import('../pages/admin/ClassManagement.jsx'));
const AttendanceMarking = lazy(() => import('../pages/admin/AttendanceMarking.jsx'));
const AttendanceRecords = lazy(() => import('../pages/admin/AttendanceRecords.jsx'));
const Reports = lazy(() => import('../pages/admin/Reports.jsx'));
const Profile = lazy(() => import('../pages/shared/Profile.jsx'));
const StudentDashboard = lazy(() => import('../pages/student/StudentDashboard.jsx'));
const AttendanceHistory = lazy(() => import('../pages/student/AttendanceHistory.jsx'));
const NotFound = lazy(() => import('../pages/NotFound.jsx'));

const PageLoader = () => <div className="flex h-64 items-center justify-center"><LoadingSpinner /></div>;

export default function AppRoutes() {
  const { user } = useAuth();
  return (
    <Suspense fallback={<PageLoader />}>
      <Routes>
        <Route element={<AuthLayout />}>
          <Route path="/login" element={<Login />} />
        </Route>
        <Route path="/admin" element={<ProtectedRoute role="admin"><DashboardLayout /></ProtectedRoute>}>
          <Route index element={<AdminDashboard />} />
          <Route path="students" element={<StudentManagement />} />
          <Route path="classes" element={<ClassManagement />} />
          <Route path="attendance" element={<AttendanceMarking />} />
          <Route path="attendance/records" element={<AttendanceRecords />} />
          <Route path="reports" element={<Reports />} />
          <Route path="profile" element={<Profile />} />
        </Route>
        <Route path="/student" element={<ProtectedRoute role="student"><DashboardLayout /></ProtectedRoute>}>
          <Route index element={<StudentDashboard />} />
          <Route path="history" element={<AttendanceHistory />} />
          <Route path="profile" element={<Profile />} />
        </Route>
        <Route path="/" element={user ? <Navigate to={user.role==='admin'?'/admin':'/student'} replace /> : <Navigate to="/login" replace />} />
        <Route path="*" element={<NotFound />} />
      </Routes>
    </Suspense>
  );
}
EOF

# ---------- Pages ----------
write_file client/src/pages/Login.jsx << 'EOF'
import { useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import Input from '../components/common/Input';
import Button from '../components/common/Button';
export default function Login() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [busy, setBusy] = useState(false);
  const { register, handleSubmit, formState:{ errors }, setValue } = useForm();
  const onSubmit = async (d) => {
    setBusy(true);
    try {
      const u = await login(d);
      toast.success(`Welcome, ${u.email}`);
      const dest = location.state?.from?.pathname || (u.role==='admin' ? '/admin' : '/student');
      navigate(dest, { replace: true });
    } catch { /* toast handled */ }
    finally { setBusy(false); }
  };
  const quick = (e) => { setValue('email', e); setValue('password', e==='admin@example.com' ? 'admin123' : 'student123'); };
  return (
    <div>
      <h1 className="text-2xl font-semibold text-ink-900">Sign in</h1>
      <p className="mt-1 text-sm text-ink-500">Access your attendance dashboard.</p>
      <form onSubmit={handleSubmit(onSubmit)} className="mt-6 space-y-4">
        <Input label="Email" type="email" autoComplete="email" placeholder="you@example.com" {...register('email',{required:'Email is required'})} error={errors.email?.message} />
        <Input label="Password" type="password" autoComplete="current-password" placeholder="••••••••" {...register('password',{required:'Password is required'})} error={errors.password?.message} />
        <Button type="submit" loading={busy} className="w-full">Sign in</Button>
      </form>
      <div className="mt-6 rounded-md border border-dashed border-border p-3 text-xs text-ink-500">
        <p className="mb-2 font-medium text-ink-700">Demo accounts</p>
        <div className="flex flex-wrap gap-2">
          <button type="button" onClick={() => quick('admin@example.com')} className="rounded bg-surface-muted px-2 py-1 hover:bg-primary-50 hover:text-primary-600">Admin</button>
          <button type="button" onClick={() => quick('aarav@example.com')} className="rounded bg-surface-muted px-2 py-1 hover:bg-primary-50 hover:text-primary-600">Student</button>
        </div>
      </div>
    </div>
  );
}
EOF

write_file client/src/pages/NotFound.jsx << 'EOF'
import { Link } from 'react-router-dom';
import Button from '../components/common/Button';
export default function NotFound() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center bg-surface-muted p-6 text-center">
      <h1 className="text-6xl font-bold text-primary-600">404</h1>
      <p className="mt-3 text-lg text-ink-700">Page not found</p>
      <p className="mt-1 text-sm text-ink-500">The page you're looking for doesn't exist.</p>
      <Link to="/" className="mt-6"><Button>Go home</Button></Link>
    </div>
  );
}
EOF

write_file client/src/pages/shared/Profile.jsx << 'EOF'
import { useNavigate } from 'react-router-dom';
import { FiLogOut } from 'react-icons/fi';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Badge from '../../components/common/Badge';
import { useAuth } from '../../context/AuthContext';
export default function Profile() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const out = () => { logout(); navigate('/login'); };
  return (
    <div className="space-y-6">
      <h2 className="text-2xl font-semibold text-ink-900">Profile</h2>
      <Card>
        <div className="flex items-center gap-4">
          <div className="flex h-16 w-16 items-center justify-center rounded-full bg-primary-50 text-xl font-semibold text-primary-600">{user?.email?.[0]?.toUpperCase()}</div>
          <div>
            <p className="text-base font-semibold text-ink-900">{user?.email}</p>
            <Badge tone={user?.role==='admin'?'primary':'neutral'} className="mt-1 capitalize">{user?.role}</Badge>
          </div>
        </div>
      </Card>
      <Card title="Account actions"><Button variant="danger" onClick={out}><FiLogOut size={16}/> Log out</Button></Card>
    </div>
  );
}
EOF

write_file client/src/pages/admin/AdminDashboard.jsx << 'EOF'
import { FiUsers, FiBookOpen, FiCheckCircle, FiXCircle } from 'react-icons/fi';
import { Line, Bar, Doughnut } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import StatCard from '../../components/common/StatCard';
import Card from '../../components/common/Card';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import { useApi } from '../../hooks/useApi';
import { dashboardService } from '../../services/dashboardService';
import { formatPercent } from '../../utils/attendance';
import { formatDate } from '../../utils/format';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler);

export default function AdminDashboard() {
  const { data, loading, error, refetch } = useApi(() => dashboardService.admin(), []);
  if (loading) return <LoadingSpinner />;
  if (error || !data) return <ErrorState onRetry={refetch} />;
  const weekly = { labels: data.weeklyTrend.map(d=>formatDate(d.date,'MMM dd')), datasets: [
    { label:'Present', data: data.weeklyTrend.map(d=>d.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent',  data: data.weeklyTrend.map(d=>d.absent),  borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)',  tension:0.35, fill:true },
  ]};
  const cls = { labels: data.classStats.map(c=>`${c.className}-${c.section}`), datasets: [{ label:'Present', data: data.classStats.map(c=>c.present), backgroundColor:'#2563EB' }]};
  const sum = { labels:['Present','Absent'], datasets: [{ data:[data.todayPresent,data.todayAbsent], backgroundColor:['#16A34A','#DC2626'], borderWidth:0 }]};
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Dashboard</h2><p className="text-sm text-ink-500">Overview of attendance across all classes.</p></div>
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="Total Students" value={data.totalStudents} icon={FiUsers} tone="primary" />
        <StatCard label="Total Classes"  value={data.totalClasses}  icon={FiBookOpen} tone="neutral" />
        <StatCard label="Today's Present" value={data.todayPresent} icon={FiCheckCircle} tone="success" />
        <StatCard label="Today's Absent"  value={data.todayAbsent}  icon={FiXCircle}    tone="danger" />
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <Card title="Weekly attendance trend" className="lg:col-span-2"><div className="h-72"><Line data={weekly} options={{ maintainAspectRatio:false }}/></div></Card>
        <Card title="Today at a glance"><div className="h-72 flex items-center justify-center"><Doughnut data={sum} options={{ maintainAspectRatio:false, plugins:{ legend:{ position:'bottom' } } }}/></div></Card>
      </div>
      <Card title="Class-wise present count (last 7 days)">
        <div className="h-72"><Bar data={cls} options={{ maintainAspectRatio:false }}/></div>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full text-sm">
            <thead className="text-left text-xs uppercase text-ink-500"><tr><th className="px-3 py-2">Class</th><th className="px-3 py-2">Students</th><th className="px-3 py-2">Present</th><th className="px-3 py-2">Attendance</th></tr></thead>
            <tbody className="divide-y divide-border">{data.classStats.map(c => (
              <tr key={c.className}><td className="px-3 py-2 font-medium text-ink-900">{c.className}-{c.section}</td><td className="px-3 py-2 text-ink-700">{c.students}</td><td className="px-3 py-2 text-ink-700">{c.present}</td><td className="px-3 py-2 text-ink-700">{formatPercent(c.percentage)}</td></tr>
            ))}</tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
EOF

# For the remaining long pages, write the full code from the spec.
# This is intentional - each file matches the specification exactly.

cat > client/src/pages/admin/StudentManagement.jsx << 'PAGE_EOF'
import { useEffect, useState } from 'react';
import { FiPlus, FiSearch, FiEdit2, FiTrash2, FiEye } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Input from '../../components/common/Input';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import Pagination from '../../components/common/Pagination';
import Modal from '../../components/common/Modal';
import ConfirmDialog from '../../components/common/ConfirmDialog';
import { studentService } from '../../services/studentService';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

const empty = { studentId:'', name:'', email:'', phone:'', department:'', classId:'', semester:1, gender:'Male', dateOfBirth:'', joiningYear:new Date().getFullYear(), status:'active' };

export default function StudentManagement() {
  const [filters, setFilters] = useState({ search:'', classId:'', status:'', department:'' });
  const [page, setPage] = useState(1);
  const debouncedSearch = useDebounce(filters.search);
  const { data, loading, error, refetch } = useApi(() => studentService.list({ ...filters, search: debouncedSearch, page, limit: 10 }), [filters.classId, filters.status, filters.department, debouncedSearch, page]);
  const { data: classes } = useApi(() => classService.list(), []);
  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState(empty);
  const [saving, setSaving] = useState(false);
  const [viewing, setViewing] = useState(null);
  const [deleting, setDeleting] = useState(null);
  const [deletingBusy, setDeletingBusy] = useState(false);

  useEffect(() => { if (editing) setForm({ ...empty, ...editing }); }, [editing]);
  const openCreate = () => { setEditing(null); setForm(empty); setFormOpen(true); };
  const openEdit = (s) => { setEditing(s); setFormOpen(true); };
  const submit = async (e) => {
    e.preventDefault(); setSaving(true);
    try {
      if (editing) { await studentService.update(editing._id, form); toast.success('Student updated successfully'); }
      else { await studentService.create(form); toast.success('Student added successfully'); }
      setFormOpen(false); refetch();
    } catch { /* toast handled */ }
    finally { setSaving(false); }
  };
  const confirmDelete = async () => {
    setDeletingBusy(true);
    try { await studentService.remove(deleting._id); toast.success('Student deleted successfully'); setDeleting(null); refetch(); }
    catch { /* toast handled */ } finally { setDeletingBusy(false); }
  };

  const columns = [
    { key: 'studentId', label: 'Student ID', render: (r) => <span className="font-medium text-ink-900">{r.studentId}</span> },
    { key: 'name', label: 'Name' },
    { key: 'email', label: 'Email' },
    { key: 'department', label: 'Department' },
    { key: 'class', label: 'Class', render: (r) => r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key: 'semester', label: 'Sem' },
    { key: 'status', label: 'Status', render: (r) => <Badge tone={r.status==='active'?'success':'neutral'}>{r.status}</Badge> },
    { key: 'actions', label: '', cellClassName: 'text-right', render: (r) => (
      <div className="flex justify-end gap-1">
        <button onClick={() => setViewing(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="View"><FiEye size={16}/></button>
        <button onClick={() => openEdit(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="Edit"><FiEdit2 size={16}/></button>
        <button onClick={() => setDeleting(r)} className="rounded p-1.5 text-ink-500 hover:bg-danger-50 hover:text-danger-500" aria-label="Delete"><FiTrash2 size={16}/></button>
      </div>
    )},
  ];

  if (error) return <ErrorState onRetry={refetch} />;
  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div><h2 className="text-2xl font-semibold text-ink-900">Students</h2><p className="text-sm text-ink-500">Manage student records.</p></div>
        <Button onClick={openCreate}><FiPlus size={16}/> Add Student</Button>
      </div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <div className="relative">
            <FiSearch className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-ink-500" size={16}/>
            <Input placeholder="Search by ID, name, email…" value={filters.search} onChange={(e) => { setFilters((f)=>({...f, search:e.target.value})); setPage(1); }} className="pl-9" />
          </div>
          <Select placeholder="All classes" value={filters.classId} onChange={(e) => { setFilters((f)=>({...f, classId:e.target.value})); setPage(1); }} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select placeholder="All statuses" value={filters.status} onChange={(e) => { setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'active',label:'Active'},{value:'inactive',label:'Inactive'}]}/>
          <Button variant="secondary" onClick={() => setFilters({ search:'', classId:'', status:'', department:'' })}>Reset</Button>
        </div>
        {loading ? <LoadingSpinner/> : (
          <>
            <Table columns={columns} rows={data?.items || []} rowKey="_id"/>
            {(!data?.items || data.items.length===0) && (
              <EmptyState title="No students yet" description="Add your first student to get started." action={<Button onClick={openCreate}><FiPlus size={16}/> Add Student</Button>}/>
            )}
            <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
          </>
        )}
      </Card>
      <Modal open={formOpen} onClose={()=>setFormOpen(false)} title={editing?'Edit student':'Add student'} size="lg">
        <form onSubmit={submit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input label="Student ID" value={form.studentId} onChange={(e)=>setForm({...form, studentId:e.target.value.toUpperCase()})} required/>
          <Input label="Full name"  value={form.name}      onChange={(e)=>setForm({...form, name:e.target.value})} required/>
          <Input label="Email" type="email" value={form.email} onChange={(e)=>setForm({...form, email:e.target.value})} required/>
          <Input label="Phone" value={form.phone} onChange={(e)=>setForm({...form, phone:e.target.value})}/>
          <Input label="Department" value={form.department} onChange={(e)=>setForm({...form, department:e.target.value})} required/>
          <Select label="Class" value={form.classId} onChange={(e)=>setForm({...form, classId:e.target.value})} required options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Input label="Semester" type="number" min={1} max={12} value={form.semester} onChange={(e)=>setForm({...form, semester:Number(e.target.value)})} required/>
          <Select label="Gender" value={form.gender} onChange={(e)=>setForm({...form, gender:e.target.value})} options={['Male','Female','Other']}/>
          <Input label="Date of birth" type="date" value={form.dateOfBirth ? form.dateOfBirth.slice(0,10) : ''} onChange={(e)=>setForm({...form, dateOfBirth:e.target.value})}/>
          <Input label="Joining year" type="number" min={2000} max={new Date().getFullYear()+1} value={form.joiningYear} onChange={(e)=>setForm({...form, joiningYear:Number(e.target.value)})} required/>
          {editing && <Select label="Status" value={form.status} onChange={(e)=>setForm({...form, status:e.target.value})} options={['active','inactive']} className="sm:col-span-2"/>}
          <div className="sm:col-span-2 mt-2 flex justify-end gap-2">
            <Button variant="secondary" type="button" onClick={()=>setFormOpen(false)}>Cancel</Button>
            <Button type="submit" loading={saving}>{editing?'Save changes':'Add student'}</Button>
          </div>
        </form>
      </Modal>
      <Modal open={!!viewing} onClose={()=>setViewing(null)} title="Student details" size="md">
        {viewing && (
          <dl className="grid grid-cols-1 gap-3 sm:grid-cols-2 text-sm">
            <Detail label="Student ID" value={viewing.studentId}/><Detail label="Name" value={viewing.name}/>
            <Detail label="Email" value={viewing.email}/><Detail label="Phone" value={viewing.phone||'—'}/>
            <Detail label="Department" value={viewing.department}/><Detail label="Class" value={viewing.classId ? `${viewing.classId.name}-${viewing.classId.section}` : '—'}/>
            <Detail label="Semester" value={viewing.semester}/><Detail label="Gender" value={viewing.gender}/>
            <Detail label="Date of birth" value={formatDate(viewing.dateOfBirth)}/><Detail label="Joining year" value={viewing.joiningYear}/>
            <Detail label="Status" value={<Badge tone={viewing.status==='active'?'success':'neutral'}>{viewing.status}</Badge>}/>
          </dl>
        )}
      </Modal>
      <ConfirmDialog open={!!deleting} onClose={()=>setDeleting(null)} onConfirm={confirmDelete} title="Delete student" message={`Are you sure you want to delete ${deleting?.name}? This cannot be undone.`} confirmText="Delete" loading={deletingBusy}/>
    </div>
  );
}
const Detail = ({ label, value }) => (<div><dt className="text-xs font-medium uppercase tracking-wide text-ink-500">{label}</dt><dd className="mt-1 text-ink-900">{value}</dd></div>);
PAGE_EOF

cat > client/src/pages/admin/ClassManagement.jsx << 'PAGE_EOF'
import { useState } from 'react';
import { FiPlus, FiEdit2, FiTrash2 } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Input from '../../components/common/Input';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Modal from '../../components/common/Modal';
import ConfirmDialog from '../../components/common/ConfirmDialog';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import EmptyState from '../../components/common/EmptyState';
import ErrorState from '../../components/common/ErrorState';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';

const empty = { name:'', department:'', year:'I', semester:1, section:'A', academicYear:'2025-2026', subjects:'', status:'active' };

export default function ClassManagement() {
  const { data: classes, loading, error, refetch } = useApi(() => classService.list(), []);
  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState(empty);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(null);
  const [deletingBusy, setDeletingBusy] = useState(false);

  const open = (cls) => { if (cls) { setEditing(cls); setForm({ ...empty, ...cls, subjects: (cls.subjects||[]).join(', ') }); } else { setEditing(null); setForm(empty); } setFormOpen(true); };
  const submit = async (e) => {
    e.preventDefault(); setSaving(true);
    try {
      const payload = { ...form, subjects: form.subjects.split(',').map(s=>s.trim()).filter(Boolean) };
      if (editing) { await classService.update(editing._id, payload); toast.success('Class updated'); }
      else { await classService.create(payload); toast.success('Class created'); }
      setFormOpen(false); refetch();
    } catch { /* toast handled */ } finally { setSaving(false); }
  };
  const confirmDelete = async () => { setDeletingBusy(true); try { await classService.remove(deleting._id); toast.success('Class deleted'); setDeleting(null); refetch(); } catch { /* toast handled */ } finally { setDeletingBusy(false); } };

  const columns = [
    { key:'name', label:'Class' }, { key:'department', label:'Department' }, { key:'year', label:'Year' }, { key:'semester', label:'Sem' },
    { key:'section', label:'Section' }, { key:'academicYear', label:'Academic Year' },
    { key:'subjects', label:'Subjects', render: (r) => r.subjects?.length || 0 },
    { key:'status', label:'Status', render: (r) => <Badge tone={r.status==='active'?'success':'neutral'}>{r.status}</Badge> },
    { key:'actions', label:'', cellClassName:'text-right', render: (r) => (
      <div className="flex justify-end gap-1">
        <button onClick={()=>open(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="Edit"><FiEdit2 size={16}/></button>
        <button onClick={()=>setDeleting(r)} className="rounded p-1.5 text-ink-500 hover:bg-danger-50 hover:text-danger-500" aria-label="Delete"><FiTrash2 size={16}/></button>
      </div>
    )},
  ];
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between"><div><h2 className="text-2xl font-semibold text-ink-900">Classes</h2><p className="text-sm text-ink-500">Manage class groups and subjects.</p></div><Button onClick={()=>open(null)}><FiPlus size={16}/> New class</Button></div>
      <Card>{loading ? <LoadingSpinner/> : (<>
        <Table columns={columns} rows={classes||[]} rowKey="_id"/>
        {(!classes || classes.length===0) && <EmptyState title="No classes yet" description="Create your first class." action={<Button onClick={()=>open(null)}>New class</Button>}/>}
      </>)}</Card>
      <Modal open={formOpen} onClose={()=>setFormOpen(false)} title={editing?'Edit class':'New class'} size="lg">
        <form onSubmit={submit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input label="Class name" value={form.name} onChange={(e)=>setForm({...form, name:e.target.value})} required placeholder="CSE - A"/>
          <Input label="Department" value={form.department} onChange={(e)=>setForm({...form, department:e.target.value})} required/>
          <Select label="Year" value={form.year} onChange={(e)=>setForm({...form, year:e.target.value})} options={['I','II','III','IV']}/>
          <Input label="Semester" type="number" min={1} max={12} value={form.semester} onChange={(e)=>setForm({...form, semester:Number(e.target.value)})} required/>
          <Input label="Section" value={form.section} onChange={(e)=>setForm({...form, section:e.target.value.toUpperCase()})} required/>
          <Input label="Academic year" value={form.academicYear} onChange={(e)=>setForm({...form, academicYear:e.target.value})} required placeholder="2025-2026"/>
          <Input label="Subjects (comma separated)" value={form.subjects} onChange={(e)=>setForm({...form, subjects:e.target.value})} className="sm:col-span-2"/>
          {editing && <Select label="Status" value={form.status} onChange={(e)=>setForm({...form, status:e.target.value})} options={['active','inactive']} className="sm:col-span-2"/>}
          <div className="sm:col-span-2 mt-2 flex justify-end gap-2"><Button variant="secondary" type="button" onClick={()=>setFormOpen(false)}>Cancel</Button><Button type="submit" loading={saving}>{editing?'Save':'Create'}</Button></div>
        </form>
      </Modal>
      <ConfirmDialog open={!!deleting} onClose={()=>setDeleting(null)} onConfirm={confirmDelete} title="Delete class" message={`Delete "${deleting?.name}"?`} confirmText="Delete" loading={deletingBusy}/>
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/admin/AttendanceMarking.jsx << 'PAGE_EOF'
import { useEffect, useState } from 'react';
import { format } from 'date-fns';
import { FiCheck, FiX, FiRotateCcw, FiSave } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Select from '../../components/common/Select';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import EmptyState from '../../components/common/EmptyState';
import Badge from '../../components/common/Badge';
import { classService } from '../../services/classService';
import { attendanceService } from '../../services/attendanceService';
import { useApi } from '../../hooks/useApi';
import clsx from '../../utils/clsx';

export default function AttendanceMarking() {
  const { data: classes } = useApi(() => classService.list(), []);
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [date, setDate] = useState(format(new Date(), 'yyyy-MM-dd'));
  const [students, setStudents] = useState([]);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [classInfo, setClassInfo] = useState(null);

  useEffect(() => {
    if (!classId) { setStudents([]); setClassInfo(null); return; }
    (async () => {
      setLoading(true);
      try {
        const data = await attendanceService.getForMarking(classId);
        setClassInfo(data.class);
        const firstSub = data.class.subjects[0] || '';
        setSubject(firstSub);
        const existing = await attendanceService.list({ classId, subject: firstSub, date, limit: 200 });
        const map = new Map((existing.items||[]).map((r)=>[r.studentId._id, r.status]));
        setStudents(data.students.map((s)=>({ ...s, status: map.get(s._id) || 'present' })));
      } catch { /* toast handled */ } finally { setLoading(false); }
    })();
  }, [classId]);

  useEffect(() => {
    if (!classId || !subject) return;
    (async () => {
      try {
        const existing = await attendanceService.list({ classId, subject, date, limit: 200 });
        const map = new Map((existing.items||[]).map((r)=>[r.studentId._id, r.status]));
        setStudents((prev)=>prev.map((s)=>({ ...s, status: map.get(s._id) || 'present' })));
      } catch { /* ignore */ }
    })();
  }, [subject, date, classId]);

  const setStatus = (id, status) => setStudents((p)=>p.map((s)=>s._id===id ? { ...s, status } : s));
  const markAll = (status) => setStudents((p)=>p.map((s)=>({ ...s, status })));
  const reset = () => setStudents((p)=>p.map((s)=>({ ...s, status: 'present' })));
  const save = async () => {
    setSaving(true);
    try {
      await attendanceService.mark({ classId, subject, date, records: students.map((s)=>({ studentId: s._id, status: s.status })) });
      toast.success('Attendance saved successfully');
    } catch { /* toast handled */ } finally { setSaving(false); }
  };

  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Mark attendance</h2><p className="text-sm text-ink-500">Select class, subject and date to begin.</p></div>
      <Card>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <Select label="Class" value={classId} onChange={(e)=>setClassId(e.target.value)} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} disabled={!classInfo} options={classInfo?.subjects||[]}/>
          <div><label className="label">Date</label><input type="date" value={date} onChange={(e)=>setDate(e.target.value)} className="input"/></div>
        </div>
      </Card>
      {classId && (
        <Card title={classInfo ? `${classInfo.name}-${classInfo.section} · ${subject}` : 'Students'} action={
          <div className="flex flex-wrap gap-2">
            <Button size="sm" variant="secondary" onClick={()=>markAll('present')}><FiCheck size={14}/> Mark all present</Button>
            <Button size="sm" variant="secondary" onClick={()=>markAll('absent')}><FiX size={14}/> Mark all absent</Button>
            <Button size="sm" variant="ghost" onClick={reset}><FiRotateCcw size={14}/> Reset</Button>
          </div>
        }>
          {loading ? <LoadingSpinner/> : students.length===0 ? <EmptyState title="No students in this class"/> : (<>
            <div className="hidden sm:block overflow-x-auto">
              <table className="w-full text-sm">
                <thead className="bg-surface-muted text-left text-xs uppercase text-ink-500"><tr><th className="px-4 py-3">Student ID</th><th className="px-4 py-3">Name</th><th className="px-4 py-3 text-right">Status</th></tr></thead>
                <tbody className="divide-y divide-border">
                  {students.map((s)=>(
                    <tr key={s._id}>
                      <td className="px-4 py-3 font-medium text-ink-900">{s.studentId}</td>
                      <td className="px-4 py-3 text-ink-700">{s.name}</td>
                      <td className="px-4 py-3"><div className="flex justify-end gap-2">
                        <StatusButton active={s.status==='present'} tone="success" onClick={()=>setStatus(s._id,'present')}>Present</StatusButton>
                        <StatusButton active={s.status==='absent'}  tone="danger"  onClick={()=>setStatus(s._id,'absent')}>Absent</StatusButton>
                      </div></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <div className="space-y-2 sm:hidden">
              {students.map((s)=>(
                <div key={s._id} className="rounded-md border border-border p-3">
                  <div className="flex items-center justify-between"><div><p className="font-medium text-ink-900">{s.name}</p><p className="text-xs text-ink-500">{s.studentId}</p></div><Badge tone={s.status==='present'?'success':'danger'}>{s.status}</Badge></div>
                  <div className="mt-3 grid grid-cols-2 gap-2">
                    <StatusButton active={s.status==='present'} tone="success" onClick={()=>setStatus(s._id,'present')}>Present</StatusButton>
                    <StatusButton active={s.status==='absent'}  tone="danger"  onClick={()=>setStatus(s._id,'absent')}>Absent</StatusButton>
                  </div>
                </div>
              ))}
            </div>
            <div className="mt-4 flex justify-end"><Button onClick={save} loading={saving}><FiSave size={16}/> Save attendance</Button></div>
          </>)}
        </Card>
      )}
    </div>
  );
}
const StatusButton = ({ active, tone, children, ...rest }) => (
  <button type="button" {...rest} className={clsx('rounded-md px-3 py-1.5 text-sm font-medium transition', active ? (tone==='success' ? 'bg-success-50 text-success-600 ring-1 ring-success-500' : 'bg-danger-50 text-danger-500 ring-1 ring-danger-500') : 'border border-border text-ink-500 hover:bg-surface-muted')}>{children}</button>
);
PAGE_EOF

cat > client/src/pages/admin/AttendanceRecords.jsx << 'PAGE_EOF'
import { useState } from 'react';
import { FiList } from 'react-icons/fi';
import Card from '../../components/common/Card';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Pagination from '../../components/common/Pagination';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { attendanceService } from '../../services/attendanceService';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

export default function AttendanceRecords() {
  const [filters, setFilters] = useState({ classId:'', subject:'', status:'', date:'' });
  const [page, setPage] = useState(1);
  const debounced = useDebounce(JSON.stringify(filters), 300);
  const { data: classes } = useApi(() => classService.list(), []);
  const { data, loading, error, refetch } = useApi(() => attendanceService.list({ ...filters, page, limit: 15 }), [debounced, page]);
  const selectedClass = (classes||[]).find((c)=>c._id===filters.classId);
  const columns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'student', label:'Student', render:(r)=>r.studentId ? `${r.studentId.name} (${r.studentId.studentId})` : '—' },
    { key:'class', label:'Class', render:(r)=>r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key:'subject', label:'Subject' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Attendance records</h2><p className="text-sm text-ink-500">Browse and filter all attendance entries.</p></div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <Select placeholder="All classes" value={filters.classId} onChange={(e)=>{ setFilters((f)=>({...f, classId:e.target.value, subject:''})); setPage(1); }} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select placeholder="All subjects" value={filters.subject} onChange={(e)=>{ setFilters((f)=>({...f, subject:e.target.value})); setPage(1); }} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <Select placeholder="All status" value={filters.status} onChange={(e)=>{ setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'present',label:'Present'},{value:'absent',label:'Absent'}]}/>
          <div><label className="label">Date</label><input type="date" value={filters.date} onChange={(e)=>{ setFilters((f)=>({...f, date:e.target.value})); setPage(1); }} className="input"/></div>
          <div className="flex items-end"><button onClick={()=>{ setFilters({ classId:'', subject:'', status:'', date:'' }); setPage(1); }} className="btn btn-secondary w-full"><FiList size={14}/> Reset</button></div>
        </div>
        {loading ? <LoadingSpinner/> : (<>
          <Table columns={columns} rows={data?.items||[]} rowKey="_id"/>
          {(!data?.items || data.items.length===0) && <EmptyState title="No attendance records" description="Try changing the filters."/>}
          <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
        </>)}
      </Card>
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/admin/Reports.jsx << 'PAGE_EOF'
import { useState } from 'react';
import { Bar, Line } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import { format } from 'date-fns';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Select from '../../components/common/Select';
import StatCard from '../../components/common/StatCard';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { FiCalendar, FiUsers, FiCheckCircle, FiXCircle } from 'react-icons/fi';
import { reportService } from '../../services/reportService';
import { classService } from '../../services/classService';
import { studentService } from '../../services/studentService';
import { useApi } from '../../hooks/useApi';
import { formatPercent } from '../../utils/attendance';
import clsx from '../../utils/clsx';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, Title, Tooltip, Legend, Filler);

const tabs = [{id:'daily',label:'Daily report'},{id:'monthly',label:'Monthly report'},{id:'student',label:'Student report'}];

export default function Reports() {
  const [tab, setTab] = useState('daily');
  const { data: classes } = useApi(() => classService.list(), []);
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Reports</h2><p className="text-sm text-ink-500">Generate daily, monthly and student-wise attendance reports.</p></div>
      <div className="flex gap-1 rounded-md border border-border bg-surface p-1 w-fit">
        {tabs.map((t)=>(<button key={t.id} onClick={()=>setTab(t.id)} className={clsx('rounded px-3 py-1.5 text-sm font-medium transition', tab===t.id ? 'bg-primary-600 text-white' : 'text-ink-700 hover:bg-surface-muted')}>{t.label}</button>))}
      </div>
      {tab==='daily' && <DailyReport classes={classes||[]}/>}
      {tab==='monthly' && <MonthlyReport classes={classes||[]}/>}
      {tab==='student' && <StudentReport classes={classes||[]}/>}
    </div>
  );
}

const useReport = (fetcher, deps) => {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [reload, setReload] = useState(0);
  const run = async () => { setLoading(true); setError(null); try { setData(await fetcher()); } catch (e) { setError(e.response?.data?.message || 'Failed to load'); } finally { setLoading(false); } };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  useEffect(() => { run(); }, [...deps, reload]);
  return { data, loading, error, refetch: () => setReload(n=>n+1) };
};
import { useEffect } from 'react';

function DailyReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [date, setDate] = useState(format(new Date(), 'yyyy-MM-dd'));
  const selectedClass = classes.find((c)=>c._id===classId);
  const { data, loading, error, refetch } = useReport(() => reportService.daily({ classId, subject, date }), [classId, subject, date]);
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setSubject(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <div><label className="label">Date</label><input type="date" value={date} onChange={(e)=>setDate(e.target.value)} className="input"/></div>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (<>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Total students" value={data.total} icon={FiUsers} tone="primary"/>
          <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
          <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
          <StatCard label="Percentage" value={formatPercent(data.percentage)} icon={FiCalendar} tone="neutral"/>
        </div>
        <Card title="Student list">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="bg-surface-muted text-left text-xs uppercase text-ink-500"><tr><th className="px-4 py-3">ID</th><th className="px-4 py-3">Name</th><th className="px-4 py-3">Status</th></tr></thead>
              <tbody className="divide-y divide-border">{data.details.map((d)=>(<tr key={d.studentId}><td className="px-4 py-3 font-medium text-ink-900">{d.studentId}</td><td className="px-4 py-3">{d.name}</td><td className="px-4 py-3"><span className={clsx('inline-flex rounded-full px-2.5 py-0.5 text-xs font-medium', d.status==='present'?'bg-success-50 text-success-600':d.status==='absent'?'bg-danger-50 text-danger-500':'bg-surface-muted text-ink-500')}>{d.status}</span></td></tr>))}</tbody>
            </table>
          </div>
        </Card>
      </>)}
    </div>
  );
}

function MonthlyReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [month, setMonth] = useState(new Date().getMonth()+1);
  const [year, setYear] = useState(new Date().getFullYear());
  const selectedClass = classes.find((c)=>c._id===classId);
  const { data, loading, error, refetch } = useReport(() => reportService.monthly({ classId, subject, month, year }), [classId, subject, month, year]);
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-4">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setSubject(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <Select label="Month" value={month} onChange={(e)=>setMonth(Number(e.target.value))} options={Array.from({length:12},(_,i)=>({value:i+1,label:format(new Date(2000,i,1),'MMMM')}))}/>
          <Select label="Year" value={year} onChange={(e)=>setYear(Number(e.target.value))} options={[year-1,year,year+1]}/>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-5">
          <StatCard label="Working days" value={data.workingDays} icon={FiCalendar} tone="neutral"/>
          <StatCard label="Total records" value={data.total} icon={FiUsers} tone="primary"/>
          <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
          <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
          <StatCard label="Percentage" value={formatPercent(data.percentage)} tone="primary"/>
        </div>
      )}
    </div>
  );
}

function StudentReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [studentId, setStudentId] = useState('');
  const { data: students } = useApi(() => classId ? studentService.list({ classId, limit: 100 }) : Promise.resolve({ items: [] }), [classId]);
  const { data, loading, error, refetch } = useReport(() => reportService.student(studentId), [studentId]);
  const subjectChart = data && { labels: data.subjectStats.map(s=>s.subject), datasets: [
    { label:'Present', data: data.subjectStats.map(s=>s.present), backgroundColor:'#16A34A' },
    { label:'Absent', data: data.subjectStats.map(s=>s.absent), backgroundColor:'#DC2626' },
  ]};
  const trendChart = data && { labels: data.monthly.map(m=>m.month), datasets: [
    { label:'Present', data: data.monthly.map(m=>m.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent', data: data.monthly.map(m=>m.absent), borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)', tension:0.35, fill:true },
  ]};
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setStudentId(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Student" value={studentId} onChange={(e)=>setStudentId(e.target.value)} disabled={!classId} options={(students?.items||[]).map((s)=>({value:s._id,label:`${s.name} (${s.studentId})`}))}/>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch} disabled={!studentId}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (<>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Overall" value={formatPercent(data.overall)} tone="primary"/>
          <StatCard label="Total" value={data.total} tone="neutral"/>
          <StatCard label="Present" value={data.present} tone="success"/>
          <StatCard label="Absent" value={data.absent} tone="danger"/>
        </div>
        {data.subjectStats.length>0 && (
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Card title="Subject-wise attendance"><div className="h-72"><Bar data={subjectChart} options={{ maintainAspectRatio:false }}/></div></Card>
            <Card title="Monthly trend"><div className="h-72"><Line data={trendChart} options={{ maintainAspectRatio:false }}/></div></Card>
          </div>
        )}
        {data.subjectStats.length===0 && <EmptyState title="No attendance data yet"/>}
      </>)}
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/student/StudentDashboard.jsx << 'PAGE_EOF'
import { FiCheckCircle, FiXCircle, FiCalendar, FiPercent } from 'react-icons/fi';
import { Bar, Doughnut, Line } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import StatCard from '../../components/common/StatCard';
import Card from '../../components/common/Card';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { useApi } from '../../hooks/useApi';
import { dashboardService } from '../../services/dashboardService';
import { authService } from '../../services/authService';
import { formatPercent, getAttendanceTone } from '../../utils/attendance';
import { formatDate, greeting } from '../../utils/format';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler);

export default function StudentDashboard() {
  const { data, loading, error, refetch } = useApi(() => dashboardService.student(), []);
  const { data: me } = useApi(() => authService.me(), []);
  if (loading || !me) return <LoadingSpinner/>;
  if (error || !data) return <ErrorState onRetry={refetch}/>;
  const tone = getAttendanceTone(data.overall);
  const fullName = me.email.split('@')[0].replace(/[._]/g,' ').replace(/\b\w/g,(c)=>c.toUpperCase());
  const monthlyChart = { labels: data.monthly.map(m=>m.month), datasets: [
    { label:'Present', data: data.monthly.map(m=>m.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent',  data: data.monthly.map(m=>m.absent),  borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)',  tension:0.35, fill:true },
  ]};
  const summaryChart = { labels:['Present','Absent'], datasets:[{ data:[data.present,data.absent], backgroundColor:['#16A34A','#DC2626'], borderWidth:0 }]};
  const subjectChart = { labels: data.subjectStats.map(s=>s.subject), datasets:[{ label:'Attendance %', data: data.subjectStats.map(s=>s.percentage||0), backgroundColor:'#2563EB' }]};
  const subjectColumns = [
    { key:'subject', label:'Subject' },
    { key:'total', label:'Total', render:(r)=>r.total },
    { key:'present', label:'Present', render:(r)=><span className="text-success-600">{r.present}</span> },
    { key:'absent', label:'Absent', render:(r)=><span className="text-danger-500">{r.absent}</span> },
    { key:'percentage', label:'Percentage', render:(r)=>{ const t=getAttendanceTone(r.percentage); return <Badge tone={t.tone}>{formatPercent(r.percentage)} · {t.label}</Badge>; } },
  ];
  const recentColumns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'subject', label:'Subject' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">{greeting()}, {fullName}</h2><p className="text-sm text-ink-500">Here's a snapshot of your attendance.</p></div>
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="Overall attendance" value={formatPercent(data.overall)} icon={FiPercent} tone={tone.tone==='neutral'?'primary':tone.tone} hint={tone.label}/>
        <StatCard label="Total classes" value={data.total} icon={FiCalendar} tone="neutral"/>
        <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
        <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <Card title="Monthly trend" className="lg:col-span-2"><div className="h-72"><Line data={monthlyChart} options={{ maintainAspectRatio:false }}/></div></Card>
        <Card title="Overall ratio"><div className="h-72 flex items-center justify-center"><Doughnut data={summaryChart} options={{ maintainAspectRatio:false, plugins:{ legend:{ position:'bottom' } } }}/></div></Card>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <Card title="Subject-wise attendance">
          {data.subjectStats.length>0 ? (<>
            <Table columns={subjectColumns} rows={data.subjectStats} rowKey="subject"/>
            <div className="mt-4 h-56"><Bar data={subjectChart} options={{ maintainAspectRatio:false, scales:{ y:{ max:100 } } }}/></div>
          </>) : <EmptyState title="No subject data yet"/>}
        </Card>
        <Card title="Recent attendance">
          {data.recent.length>0 ? <Table columns={recentColumns} rows={data.recent} rowKey="_id"/> : <EmptyState title="No recent records"/>}
        </Card>
      </div>
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/student/AttendanceHistory.jsx << 'PAGE_EOF'
import { useState } from 'react';
import Card from '../../components/common/Card';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Select from '../../components/common/Select';
import Input from '../../components/common/Input';
import Pagination from '../../components/common/Pagination';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { attendanceService } from '../../services/attendanceService';
import { authService } from '../../services/authService';
import { studentService } from '../../services/studentService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

export default function AttendanceHistory() {
  const [page, setPage] = useState(1);
  const [filters, setFilters] = useState({ month:'', year:'', status:'', subject:'' });
  const { data: me } = useApi(() => authService.me(), []);
  const { data: studentProfile } = useApi(() => me ? studentService.list({ email: me.email, limit: 1 }) : Promise.resolve({ items: [] }), [me?.email]);
  const studentId = studentProfile?.items?.[0]?._id;
  const debounced = useDebounce(JSON.stringify(filters), 300);
  const { data, loading, error, refetch } = useApi(() => studentId ? attendanceService.list({ studentId, ...filters, page, limit: 15 }) : Promise.resolve({ items: [], total: 0, page: 1, pages: 1 }), [studentId, debounced, page]);
  const columns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'subject', label:'Subject' },
    { key:'class', label:'Class', render:(r)=>r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  const yearOpts = (() => { const y = new Date().getFullYear(); return [y-1, y, y+1]; })();
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Attendance history</h2><p className="text-sm text-ink-500">Browse and filter your past attendance.</p></div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <Select placeholder="All months" value={filters.month} onChange={(e)=>{ setFilters((f)=>({...f, month:e.target.value})); setPage(1); }} options={Array.from({length:12},(_,i)=>({value:i+1,label:new Date(2000,i,1).toLocaleString('default',{month:'long'})}))}/>
          <Select placeholder="All years" value={filters.year} onChange={(e)=>{ setFilters((f)=>({...f, year:e.target.value})); setPage(1); }} options={yearOpts}/>
          <Input placeholder="Subject" value={filters.subject} onChange={(e)=>{ setFilters((f)=>({...f, subject:e.target.value})); setPage(1); }}/>
          <Select placeholder="All status" value={filters.status} onChange={(e)=>{ setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'present',label:'Present'},{value:'absent',label:'Absent'}]}/>
          <button onClick={()=>{ setFilters({ month:'', year:'', status:'', subject:'' }); setPage(1); }} className="btn btn-secondary">Reset</button>
        </div>
        {loading ? <LoadingSpinner/> : (<>
          <Table columns={columns} rows={data?.items||[]} rowKey="_id"/>
          {(!data?.items || data.items.length===0) && <EmptyState title="No records found" description="Try changing the filters."/>}
          <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
        </>)}
      </Card>
    </div>
  );
}
PAGE_EOF

# ---------- README ----------
cat > README.md << 'EOF'
# Attendify — Student Attendance Management System

Full-stack MERN-style application for managing student attendance.

## Quick start

```bash
# 1. Install everything
npm run install:all

# 2. Configure backend
cp server/.env.example server/.env
# Edit server/.env and set MONGO_URI + JWT_SECRET

# 3. Seed demo data
cd server && npm run seed && cd ..

# 4. Run (client + server concurrently)
npm run dev
#!/bin/bash
set -e

# Detect script directory
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

echo "📦 Creating project structure in: $ROOT"

# ---------- Directory structure ----------
mkdir -p server/{config,controllers,middleware,models,routes,services,utils,validators,seed}
mkdir -p client/src/{components/{common,layout},layouts,pages/{admin,student,shared},routes,services,hooks,context,utils}

# ---------- Root files ----------
cat > package.json << 'EOF'
{
  "name": "attendance-management-system",
  "version": "1.0.0",
  "private": true,
  "description": "Student Attendance Management System",
  "scripts": {
    "install:all": "npm install && cd server && npm install && cd ../client && npm install",
    "dev": "concurrently \"npm run server\" \"npm run client\"",
    "server": "cd server && npm run dev",
    "client": "cd client && npm run dev",
    "seed": "cd server && npm run seed"
  },
  "devDependencies": {
    "concurrently": "^8.2.2"
  }
}
EOF

cat > .gitignore << 'EOF'
node_modules/
*/node_modules/
.env
*/.env
!.env.example
dist/
build/
*/dist/
*/build/
*.log
.DS_Store
Thumbs.db
.vscode/
.idea/
client/.vite/
coverage/
EOF

# ---------- Server files ----------
cat > server/package.json << 'EOF'
{
  "name": "attendance-server",
  "version": "1.0.0",
  "type": "commonjs",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js",
    "seed": "node seed/seedData.js"
  },
  "dependencies": {
    "bcryptjs": "^2.4.3",
    "cors": "^2.8.5",
    "dotenv": "^16.4.5",
    "express": "^4.19.2",
    "express-rate-limit": "^7.4.0",
    "express-validator": "^7.2.0",
    "helmet": "^7.1.0",
    "jsonwebtoken": "^9.0.2",
    "mongoose": "^8.5.1",
    "morgan": "^1.10.0"
  },
  "devDependencies": {
    "nodemon": "^3.1.4"
  }
}
EOF

cat > server/.env.example << 'EOF'
PORT=5000
NODE_ENV=development
MONGO_URI=mongodb://localhost:27017/attendance_system
JWT_SECRET=replace_with_a_long_random_secret_string_min_32_chars
JWT_EXPIRE=7d
CLIENT_URL=http://localhost:5173
EOF

cat > server/config/db.js << 'EOF'
const mongoose = require('mongoose');
const connectDB = async () => {
  try {
    const conn = await mongoose.connect(process.env.MONGO_URI);
    console.log(`✅ MongoDB Connected: ${conn.connection.host}`);
  } catch (error) {
    console.error(`❌ MongoDB connection error: ${error.message}`);
    process.exit(1);
  }
};
module.exports = connectDB;
EOF

cat > server/models/User.js << 'EOF'
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const userSchema = new mongoose.Schema(
  {
    email: { type: String, required: [true,'Email is required'], unique: true, lowercase: true, trim: true,
      match: [/^\S+@\S+\.\S+$/, 'Please provide a valid email'] },
    password: { type: String, required: [true,'Password is required'], minlength: 6, select: false },
    role: { type: String, enum: ['admin','student'], default: 'student', required: true },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true, toJSON: { transform: (_d, ret) => { delete ret.password; delete ret.__v; return ret; } } }
);
userSchema.pre('save', async function (next) {
  if (!this.isModified('password')) return next();
  this.password = await bcrypt.hash(this.password, await bcrypt.genSalt(12));
  next();
});
userSchema.methods.comparePassword = function (c) { return bcrypt.compare(c, this.password); };
module.exports = mongoose.model('User', userSchema);
EOF

cat > server/models/Class.js << 'EOF'
const mongoose = require('mongoose');
const classSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    department: { type: String, required: true, trim: true },
    year: { type: String, required: true, enum: ['I','II','III','IV'] },
    semester: { type: Number, required: true, min: 1, max: 12 },
    section: { type: String, required: true, trim: true, uppercase: true },
    academicYear: { type: String, required: true },
    subjects: { type: [String], default: [] },
    status: { type: String, enum: ['active','inactive'], default: 'active' },
  },
  { timestamps: true }
);
classSchema.index({ department: 1, status: 1 });
module.exports = mongoose.model('Class', classSchema);
EOF

cat > server/models/Student.js << 'EOF'
const mongoose = require('mongoose');
const studentSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, unique: true },
    studentId: { type: String, required: true, unique: true, trim: true, uppercase: true },
    name: { type: String, required: true, trim: true },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    phone: { type: String, trim: true },
    department: { type: String, required: true, trim: true },
    classId: { type: mongoose.Schema.Types.ObjectId, ref: 'Class', required: true },
    semester: { type: Number, required: true },
    gender: { type: String, enum: ['Male','Female','Other'], required: true },
    dateOfBirth: { type: Date },
    joiningYear: { type: Number, required: true },
    status: { type: String, enum: ['active','inactive','graduated'], default: 'active' },
  },
  { timestamps: true }
);
studentSchema.index({ name: 'text', studentId: 'text', email: 'text' });
studentSchema.index({ classId: 1, status: 1 });
studentSchema.index({ department: 1, semester: 1 });
module.exports = mongoose.model('Student', studentSchema);
EOF

cat > server/models/Attendance.js << 'EOF'
const mongoose = require('mongoose');
const attendanceSchema = new mongoose.Schema(
  {
    studentId: { type: mongoose.Schema.Types.ObjectId, ref: 'Student', required: true },
    classId:   { type: mongoose.Schema.Types.ObjectId, ref: 'Class',    required: true },
    subject:   { type: String, required: true, trim: true },
    date:      { type: Date,   required: true },
    status:    { type: String, enum: ['present','absent'], required: true },
    markedBy:  { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);
attendanceSchema.index({ studentId: 1, subject: 1, date: 1 }, { unique: true });
attendanceSchema.index({ date: 1, classId: 1, subject: 1 });
attendanceSchema.index({ studentId: 1, date: -1 });
module.exports = mongoose.model('Attendance', attendanceSchema);
EOF

cat > server/utils/AppError.js << 'EOF'
class AppError extends Error {
  constructor(message, statusCode) {
    super(message);
    this.statusCode = statusCode;
    this.status = `${statusCode}`.startsWith('4') ? 'fail' : 'error';
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}
module.exports = AppError;
EOF

cat > server/utils/catchAsync.js << 'EOF'
module.exports = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
EOF

cat > server/utils/apiResponse.js << 'EOF'
exports.success = (res, data, message = 'Success', statusCode = 200) =>
  res.status(statusCode).json({ success: true, message, data });
exports.error = (res, message = 'Error', statusCode = 400) =>
  res.status(statusCode).json({ success: false, message });
EOF

cat > server/utils/attendance.js << 'EOF'
exports.calculatePercentage = (present, total) => {
  if (!total || total === 0) return null;
  return Number(((present / total) * 100).toFixed(2));
};
exports.getAttendanceStatus = (p) => {
  if (p === null) return { label: 'N/A', tone: 'neutral' };
  if (p >= 90) return { label: 'Excellent', tone: 'success' };
  if (p >= 75) return { label: 'Good', tone: 'primary' };
  if (p >= 65) return { label: 'Warning', tone: 'warning' };
  return { label: 'Critical', tone: 'danger' };
};
exports.buildSubjectStats = function (records) {
  const map = new Map();
  for (const r of records) {
    if (!map.has(r.subject)) map.set(r.subject, { subject: r.subject, total: 0, present: 0, absent: 0 });
    const e = map.get(r.subject);
    e.total += 1;
    if (r.status === 'present') e.present += 1; else e.absent += 1;
  }
  return Array.from(map.values()).map((s) => ({ ...s, percentage: this.calculatePercentage(s.present, s.total) }));
};
EOF

cat > server/utils/constants.js << 'EOF'
exports.defaultPassword = 'student123';
exports.ROLES = { ADMIN: 'admin', STUDENT: 'student' };
EOF

cat > server/middleware/auth.js << 'EOF'
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const AppError = require('../utils/AppError');
const catchAsync = require('../utils/catchAsync');

exports.protect = catchAsync(async (req, res, next) => {
  let token;
  if (req.headers.authorization?.startsWith('Bearer ')) token = req.headers.authorization.split(' ')[1];
  if (!token) return next(new AppError('Not authenticated. Please log in.', 401));
  const decoded = jwt.verify(token, process.env.JWT_SECRET);
  const user = await User.findById(decoded.id);
  if (!user || !user.isActive) return next(new AppError('User no longer exists or is inactive.', 401));
  req.user = user;
  next();
});

exports.authorize = (...roles) => (req, _res, next) => {
  if (!roles.includes(req.user.role)) return next(new AppError('You do not have permission to perform this action.', 403));
  next();
};
EOF

cat > server/middleware/error.js << 'EOF'
const AppError = require('../utils/AppError');
const handleCast = (e) => new AppError(`Invalid value for ${e.path}: ${e.value}`, 400);
const handleDup  = (e) => new AppError(`Duplicate value for ${Object.keys(e.keyValue||{})[0]||'field'}.`, 400);
const handleVal  = (e) => new AppError(`Invalid input: ${Object.values(e.errors).map(x=>x.message).join('. ')}`, 400);

module.exports = (err, _req, res, _next) => {
  let error = { ...err }; error.message = err.message; error.statusCode = err.statusCode || 500;
  if (err.name === 'CastError') error = handleCast(err);
  if (err.code === 11000) error = handleDup(err);
  if (err.name === 'ValidationError') error = handleVal(err);
  if (process.env.NODE_ENV === 'production' && error.statusCode === 500) error.message = 'Something went wrong. Please try again later.';
  res.status(error.statusCode).json({ success: false, message: error.message });
};
EOF

cat > server/middleware/validate.js << 'EOF'
const { validationResult } = require('express-validator');
const AppError = require('../utils/AppError');
module.exports = (req, _res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return next(new AppError(errors.array().map(e => e.msg).join('. '), 400));
  next();
};
EOF

cat > server/validators/authValidator.js << 'EOF'
const { body } = require('express-validator');
exports.loginValidator = [
  body('email').isEmail().withMessage('Please provide a valid email').normalizeEmail(),
  body('password').notEmpty().withMessage('Password is required'),
];
exports.registerValidator = [
  body('name').trim().notEmpty().withMessage('Name is required'),
  body('email').isEmail().withMessage('Please provide a valid email').normalizeEmail(),
  body('password').isLength({ min: 6 }).withMessage('Password must be at least 6 characters'),
  body('role').optional().isIn(['admin','student']).withMessage('Invalid role'),
];
EOF

cat > server/validators/studentValidator.js << 'EOF'
const { body } = require('express-validator');
exports.studentValidator = [
  body('name').trim().notEmpty().withMessage('Full name is required'),
  body('email').isEmail().withMessage('Please provide a valid email').normalizeEmail(),
  body('studentId').trim().notEmpty().withMessage('Student ID is required'),
  body('department').trim().notEmpty().withMessage('Department is required'),
  body('classId').isMongoId().withMessage('Valid class is required'),
  body('semester').isInt({ min: 1, max: 12 }).withMessage('Valid semester is required'),
  body('gender').isIn(['Male','Female','Other']).withMessage('Valid gender is required'),
  body('joiningYear').isInt({ min: 2000, max: new Date().getFullYear()+1 }).withMessage('Valid joining year is required'),
  body('phone').optional().isMobilePhone().withMessage('Invalid phone number'),
];
exports.updateStudentValidator = [
  body('name').optional().trim().notEmpty(),
  body('email').optional().isEmail().normalizeEmail(),
  body('semester').optional().isInt({ min: 1, max: 12 }),
  body('gender').optional().isIn(['Male','Female','Other']),
  body('status').optional().isIn(['active','inactive','graduated']),
];
EOF

cat > server/validators/attendanceValidator.js << 'EOF'
const { body } = require('express-validator');
exports.attendanceValidator = [
  body('classId').isMongoId().withMessage('Valid class is required'),
  body('subject').trim().notEmpty().withMessage('Subject is required'),
  body('date').isISO8601().withMessage('Valid date is required'),
  body('records').isArray({ min: 1 }).withMessage('At least one attendance record is required'),
  body('records.*.studentId').isMongoId().withMessage('Valid student ID is required'),
  body('records.*.status').isIn(['present','absent']).withMessage('Status must be present or absent'),
];
EOF

cat > server/services/authService.js << 'EOF'
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const AppError = require('../utils/AppError');
const signToken = (id, role) => jwt.sign({ id, role }, process.env.JWT_SECRET, { expiresIn: process.env.JWT_EXPIRE || '7d' });
exports.login = async ({ email, password }) => {
  const user = await User.findOne({ email, isActive: true }).select('+password');
  if (!user || !(await user.comparePassword(password))) throw new AppError('Invalid email or password', 401);
  return { user, token: signToken(user._id, user.role) };
};
exports.getMe = async (id) => {
  const user = await User.findById(id);
  if (!user) throw new AppError('User not found', 404);
  return user;
};
EOF

cat > server/services/studentService.js << 'EOF'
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
EOF

cat > server/services/classService.js << 'EOF'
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
EOF

cat > server/services/attendanceService.js << 'EOF'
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
EOF

cat > server/services/dashboardService.js << 'EOF'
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
EOF

cat > server/services/reportService.js << 'EOF'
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
EOF

cat > server/controllers/authController.js << 'EOF'
const authService = require('../services/authService');
const User = require('../models/User');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.login = catchAsync(async (req, res) => {
  const { user, token } = await authService.login(req.body);
  apiResponse.success(res, { token, user: { id: user._id, email: user.email, role: user.role } }, 'Logged in successfully');
});
exports.register = catchAsync(async (req, res) => {
  const u = await User.create(req.body);
  apiResponse.success(res, { id: u._id, email: u.email, role: u.role }, 'User created', 201);
});
exports.getMe = catchAsync(async (req, res) => apiResponse.success(res, await authService.getMe(req.user.id)));
EOF

cat > server/controllers/studentController.js << 'EOF'
const studentService = require('../services/studentService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.list = catchAsync(async (req, res) => apiResponse.success(res,
  await studentService.listStudents(req.query, { page: Number(req.query.page)||1, limit: Number(req.query.limit)||20 })));
exports.get = catchAsync(async (req, res) => apiResponse.success(res, await studentService.getStudent(req.params.id)));
exports.create = catchAsync(async (req, res) => apiResponse.success(res, await studentService.createStudent(req.body), 'Student added successfully', 201));
exports.update = catchAsync(async (req, res) => apiResponse.success(res, await studentService.updateStudent(req.params.id, req.body), 'Student updated successfully'));
exports.remove = catchAsync(async (req, res) => { await studentService.deleteStudent(req.params.id); apiResponse.success(res, null, 'Student deleted successfully'); });
EOF

cat > server/controllers/classController.js << 'EOF'
const classService = require('../services/classService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.list   = catchAsync(async (req, res) => apiResponse.success(res, await classService.listClasses(req.query)));
exports.get    = catchAsync(async (req, res) => apiResponse.success(res, await classService.getClass(req.params.id)));
exports.create = catchAsync(async (req, res) => apiResponse.success(res, await classService.createClass(req.body), 'Class created successfully', 201));
exports.update = catchAsync(async (req, res) => apiResponse.success(res, await classService.updateClass(req.params.id, req.body), 'Class updated successfully'));
exports.remove = catchAsync(async (req, res) => { await classService.deleteClass(req.params.id); apiResponse.success(res, null, 'Class deleted successfully'); });
EOF

cat > server/controllers/attendanceController.js << 'EOF'
const attendanceService = require('../services/attendanceService');
const catchAsync = require('../utils/catchAsync');
const apiResponse = require('../utils/apiResponse');

exports.getForMarking = catchAsync(async (req, res) => apiResponse.success(res, await attendanceService.getStudentsForMarking(req.query.classId)));
exports.list = catchAsync(async (req, res) => apiResponse.success(res,
  await attendanceService.getAttendance(req.query, { page: Number(req.query.page)||1, limit: Number(req.query.limit)||50 })));
exports.create = catchAsync(async (req, res) => apiResponse.success(res,
  await attendanceService.markAttendance({ ...req.body, markedBy: req.user.id }), 'Attendance saved successfully', 201));
EOF

cat > server/controllers/dashboardController.js << 'EOF'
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
EOF

cat > server/controllers/reportController.js << 'EOF'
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
EOF

cat > server/routes/authRoutes.js << 'EOF'
const router = require('express').Router();
const { login, register, getMe } = require('../controllers/authController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { loginValidator, registerValidator } = require('../validators/authValidator');

router.post('/login', loginValidator, validate, login);
router.post('/register', protect, authorize('admin'), registerValidator, validate, register);
router.get('/me', protect, getMe);
module.exports = router;
EOF

cat > server/routes/studentRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/studentController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { studentValidator, updateStudentValidator } = require('../validators/studentValidator');

router.get('/', protect, authorize('admin'), c.list);
router.get('/:id', protect, c.get);
router.post('/', protect, authorize('admin'), studentValidator, validate, c.create);
router.put('/:id', protect, authorize('admin'), updateStudentValidator, validate, c.update);
router.delete('/:id', protect, authorize('admin'), c.remove);
module.exports = router;
EOF

cat > server/routes/classRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/classController');
const { protect, authorize } = require('../middleware/auth');

router.get('/', protect, c.list);
router.get('/:id', protect, c.get);
router.post('/', protect, authorize('admin'), c.create);
router.put('/:id', protect, authorize('admin'), c.update);
router.delete('/:id', protect, authorize('admin'), c.remove);
module.exports = router;
EOF

cat > server/routes/attendanceRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/attendanceController');
const validate = require('../middleware/validate');
const { protect, authorize } = require('../middleware/auth');
const { attendanceValidator } = require('../validators/attendanceValidator');

router.get('/', protect, c.list);
router.get('/mark', protect, authorize('admin'), c.getForMarking);
router.post('/', protect, authorize('admin'), attendanceValidator, validate, c.create);
module.exports = router;
EOF

cat > server/routes/reportRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/reportController');
const { protect, authorize } = require('../middleware/auth');

router.get('/daily', protect, authorize('admin'), c.daily);
router.get('/monthly', protect, authorize('admin'), c.monthly);
router.get('/student/:id', protect, c.student);
module.exports = router;
EOF

cat > server/routes/dashboardRoutes.js << 'EOF'
const router = require('express').Router();
const c = require('../controllers/dashboardController');
const { protect } = require('../middleware/auth');

router.get('/admin', protect, c.admin);
router.get('/student', protect, c.student);
module.exports = router;
EOF

cat > server/app.js << 'EOF'
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const errorHandler = require('./middleware/error');

const app = express();
app.use(helmet());
app.use(cors({ origin: process.env.CLIENT_URL, credentials: true }));
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));
if (process.env.NODE_ENV === 'development') app.use(morgan('dev'));

const authLimiter = rateLimit({ windowMs: 15*60*1000, max: 30, message: { success:false, message:'Too many requests.' } });

app.use('/api/auth', authLimiter, require('./routes/authRoutes'));
app.use('/api/students', require('./routes/studentRoutes'));
app.use('/api/classes', require('./routes/classRoutes'));
app.use('/api/attendance', require('./routes/attendanceRoutes'));
app.use('/api/reports', require('./routes/reportRoutes'));
app.use('/api/dashboard', require('./routes/dashboardRoutes'));

app.get('/api/health', (_q,r) => r.json({ success:true, message:'OK' }));
app.use('/api', (_q,r) => r.status(404).json({ success:false, message:'Endpoint not found' }));
app.use(errorHandler);

module.exports = app;
EOF

cat > server/server.js << 'EOF'
require('dotenv').config();
const app = require('./app');
const connectDB = require('./config/db');
const PORT = process.env.PORT || 5000;
(async () => { await connectDB(); app.listen(PORT, () => console.log(`🚀 Server on ${PORT} (${process.env.NODE_ENV})`)); })();
EOF

cat > server/seed/seedData.js << 'EOF'
require('dotenv').config();
const connectDB = require('../config/db');
const User = require('../models/User');
const Class = require('../models/Class');
const Student = require('../models/Student');
const Attendance = require('../models/Attendance');
const { defaultPassword } = require('../utils/constants');

(async () => {
  await connectDB();
  await Promise.all([User.deleteMany({}), Class.deleteMany({}), Student.deleteMany({}), Attendance.deleteMany({})]);
  console.log('🗑️  Cleared');

  const admin = await User.create({ email: 'admin@example.com', password: 'admin123', role: 'admin' });

  const cseA = await Class.create({ name:'CSE - A', department:'Computer Science and Engineering', year:'III', semester:5, section:'A', academicYear:'2025-2026',
    subjects:['Data Structures','Operating Systems','Database Management','Computer Networks'] });
  const cseB = await Class.create({ name:'CSE - B', department:'Computer Science and Engineering', year:'II', semester:3, section:'B', academicYear:'2025-2026',
    subjects:['Mathematics','Digital Electronics','Programming in C'] });

  const seed = [
    ['CSE001','Aarav Sharma','aarav@example.com',cseA,5,'Male',2023],['CSE002','Diya Patel','diya@example.com',cseA,5,'Female',2023],
    ['CSE003','Vihaan Kumar','vihaan@example.com',cseA,5,'Male',2023],['CSE004','Ananya Singh','ananya@example.com',cseA,5,'Female',2023],
    ['CSE005','Reyansh Gupta','reyansh@example.com',cseA,5,'Male',2023],['CSE006','Ishaan Verma','ishaan@example.com',cseA,5,'Male',2023],
    ['CSE007','Saanvi Reddy','saanvi@example.com',cseA,5,'Female',2023],['CSE008','Arjun Mehta','arjun@example.com',cseA,5,'Male',2023],
    ['CSE009','Myra Joshi','myra@example.com',cseB,3,'Female',2024],['CSE010','Krish Iyer','krish@example.com',cseB,3,'Male',2024],
    ['CSE011','Aadhya Nair','aadhya@example.com',cseB,3,'Female',2024],['CSE012','Aryan Khan','aryan@example.com',cseB,3,'Male',2024],
  ];

  const students = [];
  for (const [sid,name,email,cls,sem,gender,year] of seed) {
    const u = await User.create({ email, password: defaultPassword, role: 'student' });
    students.push(await Student.create({ studentId:sid, name, email, department:cls.department, classId:cls._id, semester:sem, gender, joiningYear:year, userId:u._id }));
  }

  const today = new Date(); today.setHours(0,0,0,0);
  const recs = [];
  for (let d=0; d<30; d++) {
    const date = new Date(today); date.setDate(today.getDate()-d);
    if (date.getDay()===0 || date.getDay()===6) continue;
    for (const sub of cseA.subjects) for (const s of students) {
      if (s.classId.toString() !== cseA._id.toString()) continue;
      const r = (s.studentId.charCodeAt(s.studentId.length-1)+d) % 10;
      recs.push({ studentId: s._id, classId: cseA._id, subject: sub, date, status: r<1?'absent':'present', markedBy: admin._id });
    }
  }
  await Attendance.insertMany(recs);

  console.log('✅ Seed done');
  console.log('   Admin: admin@example.com / admin123');
  console.log(`   Students: ${seed.length} (password: ${defaultPassword})`);
  process.exit(0);
})().catch(e => { console.error('❌', e); process.exit(1); });
EOF

# ---------- Client files ----------
cat > client/package.json << 'EOF'
{
  "name": "attendance-client",
  "private": true,
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "axios": "^1.7.2",
    "chart.js": "^4.4.3",
    "date-fns": "^3.6.0",
    "react": "^18.3.1",
    "react-chartjs-2": "^5.2.0",
    "react-dom": "^18.3.1",
    "react-hook-form": "^7.52.1",
    "react-hot-toast": "^2.4.1",
    "react-icons": "^5.2.1",
    "react-router-dom": "^6.25.1"
  },
  "devDependencies": {
    "@types/react": "^18.3.3",
    "@vitejs/plugin-react": "^4.3.1",
    "autoprefixer": "^10.4.19",
    "postcss": "^8.4.39",
    "tailwindcss": "^3.4.6",
    "vite": "^5.3.3"
  }
}
EOF

cat > client/vite.config.js << 'EOF'
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'path';
export default defineConfig({
  plugins: [react()],
  resolve: { alias: { '@': path.resolve(__dirname, './src') } },
  server: { port: 5173, proxy: { '/api': { target: 'http://localhost:5000', changeOrigin: true } } },
});
EOF

cat > client/tailwind.config.js << 'EOF'
export default {
  content: ['./index.html', './src/**/*.{js,jsx}'],
  theme: {
    extend: {
      colors: {
        primary:   { 50:'#EFF6FF', 100:'#DBEAFE', 500:'#3B82F6', 600:'#2563EB', 700:'#1D4ED8' },
        success:   { 50:'#F0FDF4', 500:'#16A34A', 600:'#15803D' },
        warning:   { 50:'#FFFBEB', 500:'#F59E0B', 600:'#D97706' },
        danger:    { 50:'#FEF2F2', 500:'#DC2626', 600:'#B91C1C' },
        ink:       { 900:'#0F172A', 700:'#334155', 500:'#64748B', 300:'#CBD5E1' },
        surface:   { DEFAULT:'#FFFFFF', muted:'#F8FAFC' },
        border:    { DEFAULT:'#E2E8F0' },
      },
      borderRadius: { sm:'6px', md:'8px', lg:'12px', xl:'16px' },
      fontFamily: { sans:['Inter','system-ui','sans-serif'] },
      boxShadow: { card:'0 1px 2px 0 rgba(15,23,42,0.04), 0 1px 3px 0 rgba(15,23,42,0.06)' },
    },
  },
  plugins: [],
};
EOF

cat > client/postcss.config.js << 'EOF'
export default { plugins: { tailwindcss: {}, autoprefixer: {} } };
EOF

cat > client/index.html << 'EOF'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Attendify — Student Attendance System</title>
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet" />
  </head>
  <body class="bg-surface-muted text-ink-900 antialiased">
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
EOF

cat > client/src/index.css << 'EOF'
@tailwind base; @tailwind components; @tailwind utilities;
@layer base {
  html { font-family: 'Inter', system-ui, sans-serif; }
  body { @apply bg-surface-muted text-ink-900; }
  *, *::before, *::after { @apply border-border; }
  :focus-visible { @apply outline-none ring-2 ring-primary-500 ring-offset-2 ring-offset-white; }
}
@layer components {
  .card { @apply bg-surface rounded-lg border border-border shadow-card; }
  .input { @apply w-full rounded-md border border-border bg-surface px-3 py-2 text-sm text-ink-900 placeholder:text-ink-500 focus:border-primary-500 focus:ring-1 focus:ring-primary-500; }
  .label { @apply mb-1.5 block text-sm font-medium text-ink-700; }
  .btn  { @apply inline-flex items-center justify-center gap-2 rounded-md px-4 py-2 text-sm font-medium transition disabled:cursor-not-allowed disabled:opacity-50; }
  .btn-primary   { @apply btn bg-primary-600 text-white hover:bg-primary-700; }
  .btn-secondary { @apply btn border border-border bg-surface text-ink-700 hover:bg-surface-muted; }
  .btn-danger    { @apply btn bg-danger-500 text-white hover:bg-danger-600; }
}
EOF

cat > client/src/main.jsx << 'EOF'
import React from 'react';
import ReactDOM from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { Toaster } from 'react-hot-toast';
import App from './App.jsx';
import { AuthProvider } from './context/AuthContext.jsx';
import './index.css';
ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <BrowserRouter>
      <AuthProvider>
        <App />
        <Toaster position="top-right" toastOptions={{ duration: 3500 }} />
      </AuthProvider>
    </BrowserRouter>
  </React.StrictMode>
);
EOF

cat > client/src/App.jsx << 'EOF'
import AppRoutes from './routes/AppRoutes.jsx';
export default function App() { return <AppRoutes />; }
EOF

cat > client/src/services/api.js << 'EOF'
import axios from 'axios';
import toast from 'react-hot-toast';
const api = axios.create({ baseURL: '/api', headers: { 'Content-Type': 'application/json' } });
api.interceptors.request.use((c) => { const t = localStorage.getItem('token'); if (t) c.headers.Authorization = `Bearer ${t}`; return c; });
api.interceptors.response.use((r) => r, (e) => {
  const s = e.response?.status, m = e.response?.data?.message || 'Something went wrong';
  if (s === 401 && !window.location.pathname.startsWith('/login')) { localStorage.clear(); window.location.href = '/login'; }
  else if (s >= 500) toast.error('Server error. Please try again later.');
  else if (m && s !== 404) toast.error(m);
  return Promise.reject(e);
});
export default api;
EOF

cat > client/src/services/authService.js << 'EOF'
import api from './api';
export const authService = {
  login: (c) => api.post('/auth/login', c).then(r => r.data.data),
  me: () => api.get('/auth/me').then(r => r.data.data),
};
EOF

cat > client/src/services/studentService.js << 'EOF'
import api from './api';
export const studentService = {
  list: (p) => api.get('/students', { params: p }).then(r => r.data.data),
  get: (id) => api.get(`/students/${id}`).then(r => r.data.data),
  create: (p) => api.post('/students', p).then(r => r.data.data),
  update: (id, p) => api.put(`/students/${id}`, p).then(r => r.data.data),
  remove: (id) => api.delete(`/students/${id}`).then(r => r.data.data),
};
EOF

cat > client/src/services/classService.js << 'EOF'
import api from './api';
export const classService = {
  list: () => api.get('/classes').then(r => r.data.data),
  create: (p) => api.post('/classes', p).then(r => r.data.data),
  update: (id, p) => api.put(`/classes/${id}`, p).then(r => r.data.data),
  remove: (id) => api.delete(`/classes/${id}`).then(r => r.data.data),
};
EOF

cat > client/src/services/attendanceService.js << 'EOF'
import api from './api';
export const attendanceService = {
  list: (p) => api.get('/attendance', { params: p }).then(r => r.data.data),
  getForMarking: (classId) => api.get('/attendance/mark', { params: { classId } }).then(r => r.data.data),
  mark: (p) => api.post('/attendance', p).then(r => r.data.data),
};
EOF

cat > client/src/services/reportService.js << 'EOF'
import api from './api';
export const reportService = {
  daily: (p) => api.get('/reports/daily', { params: p }).then(r => r.data.data),
  monthly: (p) => api.get('/reports/monthly', { params: p }).then(r => r.data.data),
  student: (id) => api.get(`/reports/student/${id}`).then(r => r.data.data),
};
EOF

cat > client/src/services/dashboardService.js << 'EOF'
import api from './api';
export const dashboardService = {
  admin: () => api.get('/dashboard/admin').then(r => r.data.data),
  student: () => api.get('/dashboard/student').then(r => r.data.data),
};
EOF

cat > client/src/context/AuthContext.jsx << 'EOF'
import { createContext, useContext, useEffect, useState, useCallback } from 'react';
import { authService } from '../services/authService';
const Ctx = createContext(null);
export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => { try { return JSON.parse(localStorage.getItem('user')); } catch { return null; } });
  const [token, setToken] = useState(localStorage.getItem('token'));
  const [loading, setLoading] = useState(!!token);
  useEffect(() => {
    let c = false;
    (async () => {
      if (!token) { setLoading(false); return; }
      try { const me = await authService.me(); if (!c) { const s = { id: me._id, email: me.email, role: me.role }; setUser(s); localStorage.setItem('user', JSON.stringify(s)); } }
      catch { if (!c) logout(); }
      finally { if (!c) setLoading(false); }
    })();
    return () => { c = true; };
  }, [token]);
  const login = useCallback(async (creds) => {
    const { user: u, token: t } = await authService.login(creds);
    localStorage.setItem('token', t); localStorage.setItem('user', JSON.stringify(u)); setToken(t); setUser(u);
    return u;
  }, []);
  const logout = useCallback(() => { localStorage.clear(); setToken(null); setUser(null); }, []);
  return <Ctx.Provider value={{ user, token, login, logout, loading }}>{children}</Ctx.Provider>;
}
export const useAuth = () => { const c = useContext(Ctx); if (!c) throw new Error('useAuth outside AuthProvider'); return c; };
EOF

cat > client/src/hooks/useDebounce.js << 'EOF'
import { useEffect, useState } from 'react';
export function useDebounce(value, delay = 400) {
  const [d, setD] = useState(value);
  useEffect(() => { const id = setTimeout(() => setD(value), delay); return () => clearTimeout(id); }, [value, delay]);
  return d;
}
EOF

cat > client/src/hooks/useApi.js << 'EOF'
import { useEffect, useState, useCallback } from 'react';
export function useApi(fetcher, deps = []) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const run = useCallback(async () => {
    setLoading(true); setError(null);
    try { setData(await fetcher()); } catch (e) { setError(e.response?.data?.message || e.message || 'Request failed'); }
    finally { setLoading(false); }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  useEffect(() => { run(); }, [run]);
  return { data, loading, error, refetch: run, setData };
}
EOF

cat > client/src/utils/clsx.js << 'EOF'
export default function clsx(...a) { return a.flat().filter(Boolean).join(' '); }
EOF

cat > client/src/utils/format.js << 'EOF'
import { format, formatDistanceToNow, parseISO } from 'date-fns';
export const formatDate = (d, f='MMM dd, yyyy') => d ? format(typeof d==='string' ? parseISO(d) : d, f) : '—';
export const formatDateTime = (d) => d ? format(typeof d==='string' ? parseISO(d) : d, 'MMM dd, yyyy · h:mm a') : '—';
export const timeAgo = (d) => d ? formatDistanceToNow(typeof d==='string' ? parseISO(d) : d, { addSuffix: true }) : '—';
export const greeting = () => { const h = new Date().getHours(); return h<12 ? 'Good morning' : h<17 ? 'Good afternoon' : 'Good evening'; };
EOF

cat > client/src/utils/attendance.js << 'EOF'
export const formatPercent = (p) => (p === null || p === undefined ? 'N/A' : `${p}%`);
export const getAttendanceTone = (p) => {
  if (p === null || p === undefined) return { label: 'N/A', tone: 'neutral' };
  if (p >= 90) return { label: 'Excellent', tone: 'success' };
  if (p >= 75) return { label: 'Good', tone: 'primary' };
  if (p >= 65) return { label: 'Warning', tone: 'warning' };
  return { label: 'Critical', tone: 'danger' };
};
EOF

# ---------- Common components ----------
cat > client/src/components/common/Button.jsx << 'EOF'
import clsx from '../../utils/clsx';
const V = { primary:'bg-primary-600 text-white hover:bg-primary-700', secondary:'border border-border bg-surface text-ink-700 hover:bg-surface-muted', danger:'bg-danger-500 text-white hover:bg-danger-600', ghost:'text-ink-700 hover:bg-surface-muted' };
const S = { sm:'px-3 py-1.5 text-sm', md:'px-4 py-2 text-sm', lg:'px-5 py-2.5 text-base' };
export default function Button({ children, variant='primary', size='md', className, loading, disabled, type='button', ...rest }) {
  return (
    <button type={type} disabled={disabled||loading} className={clsx('inline-flex items-center justify-center gap-2 rounded-md font-medium transition', V[variant], S[size], className)} {...rest}>
      {loading && <span className="h-4 w-4 animate-spin rounded-full border-2 border-white/30 border-t-white" />}
      {children}
    </button>
  );
}
EOF

cat > client/src/components/common/Input.jsx << 'EOF'
import { forwardRef } from 'react';
import clsx from '../../utils/clsx';
const Input = forwardRef(function Input({ label, error, hint, className, id, ...rest }, ref) {
  const i = id || `i-${Math.random().toString(36).slice(2,9)}`;
  return (
    <div className="w-full">
      {label && <label htmlFor={i} className="label">{label}</label>}
      <input ref={ref} id={i} className={clsx('input', error && 'border-danger-500', className)} aria-invalid={!!error} {...rest} />
      {error ? <p className="mt-1 text-xs text-danger-500">{error}</p> : hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
    </div>
  );
});
export default Input;
EOF

cat > client/src/components/common/Select.jsx << 'EOF'
import { forwardRef } from 'react';
import clsx from '../../utils/clsx';
const Select = forwardRef(function Select({ label, error, options=[], className, id, placeholder, ...rest }, ref) {
  const i = id || `s-${Math.random().toString(36).slice(2,9)}`;
  return (
    <div className="w-full">
      {label && <label htmlFor={i} className="label">{label}</label>}
      <select ref={ref} id={i} className={clsx('input', error && 'border-danger-500', className)} {...rest}>
        {placeholder && <option value="">{placeholder}</option>}
        {options.map((o) => typeof o==='string' ? <option key={o} value={o}>{o}</option> : <option key={o.value} value={o.value}>{o.label}</option>)}
      </select>
      {error && <p className="mt-1 text-xs text-danger-500">{error}</p>}
    </div>
  );
});
export default Select;
EOF

cat > client/src/components/common/Modal.jsx << 'EOF'
import { useEffect } from 'react';
import { FiX } from 'react-icons/fi';
const S = { sm:'max-w-sm', md:'max-w-lg', lg:'max-w-2xl', xl:'max-w-4xl' };
export default function Modal({ open, onClose, title, children, size='md' }) {
  useEffect(() => { if (!open) return; const p = document.body.style.overflow; document.body.style.overflow = 'hidden'; return () => { document.body.style.overflow = p; }; }, [open]);
  useEffect(() => { if (!open) return; const k = (e) => e.key==='Escape' && onClose(); window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k); }, [open, onClose]);
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-ink-900/50 backdrop-blur-sm" onClick={onClose} aria-hidden="true" />
      <div role="dialog" aria-modal="true" aria-labelledby="modal-title" className={`relative w-full ${S[size]} rounded-lg bg-surface shadow-xl`}>
        <div className="flex items-center justify-between border-b border-border px-5 py-3">
          <h2 id="modal-title" className="text-base font-semibold text-ink-900">{title}</h2>
          <button onClick={onClose} className="rounded-md p-1 text-ink-500 hover:bg-surface-muted" aria-label="Close"><FiX size={18} /></button>
        </div>
        <div className="max-h-[70vh] overflow-y-auto p-5">{children}</div>
      </div>
    </div>
  );
}
EOF

cat > client/src/components/common/ConfirmDialog.jsx << 'EOF'
import Modal from './Modal';
import Button from './Button';
export default function ConfirmDialog({ open, onClose, onConfirm, title='Are you sure?', message, confirmText='Confirm', variant='danger', loading }) {
  return (
    <Modal open={open} onClose={onClose} title={title} size="sm">
      <p className="text-sm text-ink-700">{message}</p>
      <div className="mt-5 flex justify-end gap-2">
        <Button variant="secondary" onClick={onClose} disabled={loading}>Cancel</Button>
        <Button variant={variant} onClick={onConfirm} loading={loading}>{confirmText}</Button>
      </div>
    </Modal>
  );
}
EOF

cat > client/src/components/common/Badge.jsx << 'EOF'
import clsx from '../../utils/clsx';
const T = { success:'bg-success-50 text-success-600', warning:'bg-warning-50 text-warning-600', danger:'bg-danger-50 text-danger-500', primary:'bg-primary-50 text-primary-600', neutral:'bg-surface-muted text-ink-700' };
export default function Badge({ children, tone='neutral', className, icon: Icon }) {
  return <span className={clsx('inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-medium', T[tone], className)}>{Icon && <Icon size={12} />}{children}</span>;
}
EOF

cat > client/src/components/common/Card.jsx << 'EOF'
import clsx from '../../utils/clsx';
export default function Card({ children, className, title, action }) {
  return (
    <div className={clsx('card', className)}>
      {(title || action) && <div className="flex items-center justify-between border-b border-border px-5 py-3">{title && <h3 className="text-sm font-semibold text-ink-900">{title}</h3>}{action}</div>}
      <div className="p-5">{children}</div>
    </div>
  );
}
EOF

cat > client/src/components/common/StatCard.jsx << 'EOF'
import clsx from '../../utils/clsx';
const T = { primary:'bg-primary-50 text-primary-600', success:'bg-success-50 text-success-600', warning:'bg-warning-50 text-warning-600', danger:'bg-danger-50 text-danger-500', neutral:'bg-surface-muted text-ink-700' };
export default function StatCard({ label, value, icon: Icon, tone='primary', hint }) {
  return (
    <div className="card p-5">
      <div className="flex items-start justify-between">
        <div>
          <p className="text-xs font-medium uppercase tracking-wide text-ink-500">{label}</p>
          <p className="mt-2 text-2xl font-semibold text-ink-900">{value}</p>
          {hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
        </div>
        {Icon && <div className={clsx('rounded-md p-2', T[tone])}><Icon size={20} /></div>}
      </div>
    </div>
  );
}
EOF

cat > client/src/components/common/LoadingSpinner.jsx << 'EOF'
import clsx from '../../utils/clsx';
export default function LoadingSpinner({ className, label }) {
  return <div className={clsx('flex items-center justify-center gap-2 py-10 text-ink-500', className)} role="status"><span className="h-5 w-5 animate-spin rounded-full border-2 border-ink-300 border-t-primary-600" />{label && <span className="text-sm">{label}</span>}</div>;
}
EOF

cat > client/src/components/common/EmptyState.jsx << 'EOF'
export default function EmptyState({ icon: Icon, title, description, action }) {
  return (
    <div className="flex flex-col items-center justify-center py-12 text-center">
      {Icon && <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-full bg-surface-muted text-ink-500"><Icon size={24} /></div>}
      <h3 className="text-sm font-semibold text-ink-900">{title}</h3>
      {description && <p className="mt-1 max-w-sm text-sm text-ink-500">{description}</p>}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
EOF

cat > client/src/components/common/ErrorState.jsx << 'EOF'
import Button from './Button';
import { FiAlertCircle } from 'react-icons/fi';
export default function ErrorState({ message='Unable to load data. Please try again.', onRetry }) {
  return (
    <div className="flex flex-col items-center justify-center py-12 text-center">
      <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-full bg-danger-50 text-danger-500"><FiAlertCircle size={24} /></div>
      <p className="text-sm text-ink-700">{message}</p>
      {onRetry && <Button variant="secondary" size="sm" className="mt-4" onClick={onRetry}>Try again</Button>}
    </div>
  );
}
EOF

cat > client/src/components/common/Pagination.jsx << 'EOF'
import { FiChevronLeft, FiChevronRight } from 'react-icons/fi';
import Button from './Button';
export default function Pagination({ page, pages, onChange }) {
  if (!pages || pages <= 1) return null;
  return (
    <div className="flex items-center justify-between border-t border-border px-4 py-3 text-sm">
      <p className="text-ink-500">Page <span className="font-medium text-ink-900">{page}</span> of {pages}</p>
      <div className="flex gap-2">
        <Button variant="secondary" size="sm" disabled={page<=1} onClick={() => onChange(page-1)}><FiChevronLeft size={14}/> Previous</Button>
        <Button variant="secondary" size="sm" disabled={page>=pages} onClick={() => onChange(page+1)}>Next <FiChevronRight size={14}/></Button>
      </div>
    </div>
  );
}
EOF

cat > client/src/components/common/Table.jsx << 'EOF'
import clsx from '../../utils/clsx';
export default function Table({ columns, rows, loading, empty, rowKey='id' }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm">
        <thead className="bg-surface-muted text-left text-xs font-medium uppercase tracking-wide text-ink-500">
          <tr>{columns.map((c) => <th key={c.key} className={clsx('whitespace-nowrap px-4 py-3', c.className)}>{c.label}</th>)}</tr>
        </thead>
        <tbody className="divide-y divide-border">
          {loading ? <tr><td colSpan={columns.length} className="py-12 text-center text-ink-500">Loading…</td></tr>
          : rows.length === 0 ? <tr><td colSpan={columns.length} className="py-12 text-center text-ink-500">{empty || 'No records found'}</td></tr>
          : rows.map((row) => (
            <tr key={row[rowKey]} className="hover:bg-surface-muted/50">
              {columns.map((c) => <td key={c.key} className={clsx('whitespace-nowrap px-4 py-3 text-ink-700', c.cellClassName)}>{c.render ? c.render(row) : row[c.key]}</td>)}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
EOF

# ---------- Layout components ----------
cat > client/src/components/layout/Sidebar.jsx << 'EOF'
import { NavLink, useNavigate } from 'react-router-dom';
import { FiGrid, FiClipboard, FiUsers, FiBookOpen, FiPieChart, FiUser, FiLogOut } from 'react-icons/fi';
import { useAuth } from '../../context/AuthContext';
import clsx from '../../utils/clsx';

const items = {
  admin: [
    { to: '/admin',            label: 'Dashboard',  icon: FiGrid,      end: true },
    { to: '/admin/attendance', label: 'Attendance', icon: FiClipboard, end: false },
    { to: '/admin/students',   label: 'Students',   icon: FiUsers,     end: false },
    { to: '/admin/classes',    label: 'Classes',    icon: FiBookOpen,  end: false },
    { to: '/admin/reports',    label: 'Reports',    icon: FiPieChart,  end: false },
    { to: '/admin/profile',    label: 'Profile',    icon: FiUser,      end: false },
  ],
  student: [
    { to: '/student',          label: 'Dashboard',  icon: FiGrid,      end: true },
    { to: '/student/history',  label: 'History',    icon: FiClipboard, end: false },
    { to: '/student/profile',  label: 'Profile',    icon: FiUser,      end: false },
  ],
};

export default function Sidebar({ onNavigate }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const links = items[user?.role] || [];
  const out = () => { logout(); navigate('/login'); };
  return (
    <div className="flex h-full flex-col">
      <div className="flex h-16 items-center border-b border-border px-5">
        <div className="flex items-center gap-2">
          <div className="flex h-8 w-8 items-center justify-center rounded-md bg-primary-600 text-sm font-bold text-white">A</div>
          <span className="text-base font-semibold text-ink-900">Attendify</span>
        </div>
      </div>
      <nav className="flex-1 space-y-1 p-3">
        {links.map((l) => (
          <NavLink key={l.to} to={l.to} end={l.end} onClick={onNavigate}
            className={({ isActive }) => clsx('flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition', isActive ? 'bg-primary-50 text-primary-600' : 'text-ink-700 hover:bg-surface-muted')}>
            <l.icon size={18} />{l.label}
          </NavLink>
        ))}
      </nav>
      <div className="border-t border-border p-3">
        <div className="mb-2 rounded-md p-2">
          <p className="truncate text-sm font-medium text-ink-900">{user?.email}</p>
          <p className="text-xs capitalize text-ink-500">{user?.role}</p>
        </div>
        <button onClick={out} className="flex w-full items-center gap-3 rounded-md px-3 py-2 text-sm font-medium text-ink-700 hover:bg-surface-muted"><FiLogOut size={18}/> Logout</button>
      </div>
    </div>
  );
}
EOF

cat > client/src/components/layout/Topbar.jsx << 'EOF'
import { useLocation } from 'react-router-dom';
import { FiMenu, FiBell } from 'react-icons/fi';
import { useAuth } from '../../context/AuthContext';
const T = {
  '/admin':'Dashboard','/admin/attendance':'Attendance','/admin/students':'Students','/admin/classes':'Classes','/admin/reports':'Reports','/admin/profile':'Profile','/admin/attendance/records':'Records',
  '/student':'Dashboard','/student/history':'Attendance History','/student/profile':'Profile',
};
export default function Topbar({ onMenuClick }) {
  const { user } = useAuth();
  const { pathname } = useLocation();
  const title = T[pathname] || 'Dashboard';
  return (
    <header className="sticky top-0 z-30 flex h-16 items-center justify-between border-b border-border bg-surface px-4 md:px-6">
      <div className="flex items-center gap-3">
        <button onClick={onMenuClick} className="rounded-md p-2 text-ink-700 hover:bg-surface-muted lg:hidden" aria-label="Open menu"><FiMenu size={20} /></button>
        <div><p className="text-xs text-ink-500">Welcome back</p><h1 className="text-base font-semibold text-ink-900">{title}</h1></div>
      </div>
      <div className="flex items-center gap-2">
        <button className="rounded-md p-2 text-ink-700 hover:bg-surface-muted" aria-label="Notifications"><FiBell size={18} /></button>
        <div className="flex h-9 w-9 items-center justify-center rounded-full bg-primary-50 text-sm font-semibold text-primary-600">{user?.email?.[0]?.toUpperCase() || 'U'}</div>
      </div>
    </header>
  );
}
EOF

cat > client/src/components/layout/MobileDrawer.jsx << 'EOF'
import { useEffect } from 'react';
import Sidebar from './Sidebar';
export default function MobileDrawer({ open, onClose }) {
  useEffect(() => { const k = (e) => e.key==='Escape' && onClose(); if (open) window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k); }, [open, onClose]);
  return (
    <div className={`fixed inset-0 z-40 lg:hidden ${open ? '' : 'pointer-events-none'}`} aria-hidden={!open}>
      <div className={`absolute inset-0 bg-ink-900/50 transition-opacity ${open ? 'opacity-100' : 'opacity-0'}`} onClick={onClose} />
      <aside className={`absolute inset-y-0 left-0 w-72 max-w-[85vw] bg-surface shadow-xl transition-transform ${open ? 'translate-x-0' : '-translate-x-full'}`}>
        <Sidebar onNavigate={onClose} />
      </aside>
    </div>
  );
}
EOF

cat > client/src/layouts/DashboardLayout.jsx << 'EOF'
import { useState } from 'react';
import { Outlet } from 'react-router-dom';
import Sidebar from '../components/layout/Sidebar';
import Topbar from '../components/layout/Topbar';
import MobileDrawer from '../components/layout/MobileDrawer';
export default function DashboardLayout() {
  const [open, setOpen] = useState(false);
  return (
    <div className="flex h-screen overflow-hidden bg-surface-muted">
      <aside className="hidden w-64 shrink-0 border-r border-border bg-surface lg:block"><Sidebar /></aside>
      <MobileDrawer open={open} onClose={() => setOpen(false)} />
      <div className="flex flex-1 flex-col overflow-hidden">
        <Topbar onMenuClick={() => setOpen(true)} />
        <main className="flex-1 overflow-y-auto p-4 md:p-6"><div className="mx-auto max-w-7xl"><Outlet /></div></main>
      </div>
    </div>
  );
}
EOF

cat > client/src/layouts/AuthLayout.jsx << 'EOF'
import { Outlet, Link } from 'react-router-dom';
export default function AuthLayout() {
  return (
    <div className="flex min-h-screen items-center justify-center bg-surface-muted p-4">
      <div className="w-full max-w-md">
        <Link to="/" className="mb-8 flex items-center justify-center gap-2">
          <div className="flex h-10 w-10 items-center justify-center rounded-md bg-primary-600 text-base font-bold text-white">A</div>
          <span className="text-xl font-semibold text-ink-900">Attendify</span>
        </Link>
        <div className="card p-6 sm:p-8"><Outlet /></div>
      </div>
    </div>
  );
}
EOF

# ---------- Routes ----------
cat > client/src/routes/ProtectedRoute.jsx << 'EOF'
import { Navigate, useLocation } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import LoadingSpinner from '../components/common/LoadingSpinner';
export default function ProtectedRoute({ children, role }) {
  const { user, loading } = useAuth();
  const loc = useLocation();
  if (loading) return <div className="flex h-screen items-center justify-center"><LoadingSpinner /></div>;
  if (!user) return <Navigate to="/login" state={{ from: loc }} replace />;
  if (role && user.role !== role) return <Navigate to={user.role==='admin' ? '/admin' : '/student'} replace />;
  return children;
}
EOF

# Because of the large page components, we'll write them to file directly.
# (For brevity in this single script the pages are stored as one large file
# that exports all of them — AppRoutes will lazy-load via a single chunk.)
# To keep the structure exactly as the spec, write each page to its own file.

# Reuse a helper to write multi-line file content from a delimiter
write_file() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat > "$path"
}

write_file client/src/routes/AppRoutes.jsx << 'EOF'
import { Routes, Route, Navigate } from 'react-router-dom';
import { lazy, Suspense } from 'react';
import { useAuth } from '../context/AuthContext';
import AuthLayout from '../layouts/AuthLayout';
import DashboardLayout from '../layouts/DashboardLayout';
import ProtectedRoute from './ProtectedRoute';
import LoadingSpinner from '../components/common/LoadingSpinner';

const Login = lazy(() => import('../pages/Login.jsx'));
const AdminDashboard = lazy(() => import('../pages/admin/AdminDashboard.jsx'));
const StudentManagement = lazy(() => import('../pages/admin/StudentManagement.jsx'));
const ClassManagement = lazy(() => import('../pages/admin/ClassManagement.jsx'));
const AttendanceMarking = lazy(() => import('../pages/admin/AttendanceMarking.jsx'));
const AttendanceRecords = lazy(() => import('../pages/admin/AttendanceRecords.jsx'));
const Reports = lazy(() => import('../pages/admin/Reports.jsx'));
const Profile = lazy(() => import('../pages/shared/Profile.jsx'));
const StudentDashboard = lazy(() => import('../pages/student/StudentDashboard.jsx'));
const AttendanceHistory = lazy(() => import('../pages/student/AttendanceHistory.jsx'));
const NotFound = lazy(() => import('../pages/NotFound.jsx'));

const PageLoader = () => <div className="flex h-64 items-center justify-center"><LoadingSpinner /></div>;

export default function AppRoutes() {
  const { user } = useAuth();
  return (
    <Suspense fallback={<PageLoader />}>
      <Routes>
        <Route element={<AuthLayout />}>
          <Route path="/login" element={<Login />} />
        </Route>
        <Route path="/admin" element={<ProtectedRoute role="admin"><DashboardLayout /></ProtectedRoute>}>
          <Route index element={<AdminDashboard />} />
          <Route path="students" element={<StudentManagement />} />
          <Route path="classes" element={<ClassManagement />} />
          <Route path="attendance" element={<AttendanceMarking />} />
          <Route path="attendance/records" element={<AttendanceRecords />} />
          <Route path="reports" element={<Reports />} />
          <Route path="profile" element={<Profile />} />
        </Route>
        <Route path="/student" element={<ProtectedRoute role="student"><DashboardLayout /></ProtectedRoute>}>
          <Route index element={<StudentDashboard />} />
          <Route path="history" element={<AttendanceHistory />} />
          <Route path="profile" element={<Profile />} />
        </Route>
        <Route path="/" element={user ? <Navigate to={user.role==='admin'?'/admin':'/student'} replace /> : <Navigate to="/login" replace />} />
        <Route path="*" element={<NotFound />} />
      </Routes>
    </Suspense>
  );
}
EOF

# ---------- Pages ----------
write_file client/src/pages/Login.jsx << 'EOF'
import { useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import Input from '../components/common/Input';
import Button from '../components/common/Button';
export default function Login() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [busy, setBusy] = useState(false);
  const { register, handleSubmit, formState:{ errors }, setValue } = useForm();
  const onSubmit = async (d) => {
    setBusy(true);
    try {
      const u = await login(d);
      toast.success(`Welcome, ${u.email}`);
      const dest = location.state?.from?.pathname || (u.role==='admin' ? '/admin' : '/student');
      navigate(dest, { replace: true });
    } catch { /* toast handled */ }
    finally { setBusy(false); }
  };
  const quick = (e) => { setValue('email', e); setValue('password', e==='admin@example.com' ? 'admin123' : 'student123'); };
  return (
    <div>
      <h1 className="text-2xl font-semibold text-ink-900">Sign in</h1>
      <p className="mt-1 text-sm text-ink-500">Access your attendance dashboard.</p>
      <form onSubmit={handleSubmit(onSubmit)} className="mt-6 space-y-4">
        <Input label="Email" type="email" autoComplete="email" placeholder="you@example.com" {...register('email',{required:'Email is required'})} error={errors.email?.message} />
        <Input label="Password" type="password" autoComplete="current-password" placeholder="••••••••" {...register('password',{required:'Password is required'})} error={errors.password?.message} />
        <Button type="submit" loading={busy} className="w-full">Sign in</Button>
      </form>
      <div className="mt-6 rounded-md border border-dashed border-border p-3 text-xs text-ink-500">
        <p className="mb-2 font-medium text-ink-700">Demo accounts</p>
        <div className="flex flex-wrap gap-2">
          <button type="button" onClick={() => quick('admin@example.com')} className="rounded bg-surface-muted px-2 py-1 hover:bg-primary-50 hover:text-primary-600">Admin</button>
          <button type="button" onClick={() => quick('aarav@example.com')} className="rounded bg-surface-muted px-2 py-1 hover:bg-primary-50 hover:text-primary-600">Student</button>
        </div>
      </div>
    </div>
  );
}
EOF

write_file client/src/pages/NotFound.jsx << 'EOF'
import { Link } from 'react-router-dom';
import Button from '../components/common/Button';
export default function NotFound() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center bg-surface-muted p-6 text-center">
      <h1 className="text-6xl font-bold text-primary-600">404</h1>
      <p className="mt-3 text-lg text-ink-700">Page not found</p>
      <p className="mt-1 text-sm text-ink-500">The page you're looking for doesn't exist.</p>
      <Link to="/" className="mt-6"><Button>Go home</Button></Link>
    </div>
  );
}
EOF

write_file client/src/pages/shared/Profile.jsx << 'EOF'
import { useNavigate } from 'react-router-dom';
import { FiLogOut } from 'react-icons/fi';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Badge from '../../components/common/Badge';
import { useAuth } from '../../context/AuthContext';
export default function Profile() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const out = () => { logout(); navigate('/login'); };
  return (
    <div className="space-y-6">
      <h2 className="text-2xl font-semibold text-ink-900">Profile</h2>
      <Card>
        <div className="flex items-center gap-4">
          <div className="flex h-16 w-16 items-center justify-center rounded-full bg-primary-50 text-xl font-semibold text-primary-600">{user?.email?.[0]?.toUpperCase()}</div>
          <div>
            <p className="text-base font-semibold text-ink-900">{user?.email}</p>
            <Badge tone={user?.role==='admin'?'primary':'neutral'} className="mt-1 capitalize">{user?.role}</Badge>
          </div>
        </div>
      </Card>
      <Card title="Account actions"><Button variant="danger" onClick={out}><FiLogOut size={16}/> Log out</Button></Card>
    </div>
  );
}
EOF

write_file client/src/pages/admin/AdminDashboard.jsx << 'EOF'
import { FiUsers, FiBookOpen, FiCheckCircle, FiXCircle } from 'react-icons/fi';
import { Line, Bar, Doughnut } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import StatCard from '../../components/common/StatCard';
import Card from '../../components/common/Card';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import { useApi } from '../../hooks/useApi';
import { dashboardService } from '../../services/dashboardService';
import { formatPercent } from '../../utils/attendance';
import { formatDate } from '../../utils/format';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler);

export default function AdminDashboard() {
  const { data, loading, error, refetch } = useApi(() => dashboardService.admin(), []);
  if (loading) return <LoadingSpinner />;
  if (error || !data) return <ErrorState onRetry={refetch} />;
  const weekly = { labels: data.weeklyTrend.map(d=>formatDate(d.date,'MMM dd')), datasets: [
    { label:'Present', data: data.weeklyTrend.map(d=>d.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent',  data: data.weeklyTrend.map(d=>d.absent),  borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)',  tension:0.35, fill:true },
  ]};
  const cls = { labels: data.classStats.map(c=>`${c.className}-${c.section}`), datasets: [{ label:'Present', data: data.classStats.map(c=>c.present), backgroundColor:'#2563EB' }]};
  const sum = { labels:['Present','Absent'], datasets: [{ data:[data.todayPresent,data.todayAbsent], backgroundColor:['#16A34A','#DC2626'], borderWidth:0 }]};
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Dashboard</h2><p className="text-sm text-ink-500">Overview of attendance across all classes.</p></div>
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="Total Students" value={data.totalStudents} icon={FiUsers} tone="primary" />
        <StatCard label="Total Classes"  value={data.totalClasses}  icon={FiBookOpen} tone="neutral" />
        <StatCard label="Today's Present" value={data.todayPresent} icon={FiCheckCircle} tone="success" />
        <StatCard label="Today's Absent"  value={data.todayAbsent}  icon={FiXCircle}    tone="danger" />
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <Card title="Weekly attendance trend" className="lg:col-span-2"><div className="h-72"><Line data={weekly} options={{ maintainAspectRatio:false }}/></div></Card>
        <Card title="Today at a glance"><div className="h-72 flex items-center justify-center"><Doughnut data={sum} options={{ maintainAspectRatio:false, plugins:{ legend:{ position:'bottom' } } }}/></div></Card>
      </div>
      <Card title="Class-wise present count (last 7 days)">
        <div className="h-72"><Bar data={cls} options={{ maintainAspectRatio:false }}/></div>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full text-sm">
            <thead className="text-left text-xs uppercase text-ink-500"><tr><th className="px-3 py-2">Class</th><th className="px-3 py-2">Students</th><th className="px-3 py-2">Present</th><th className="px-3 py-2">Attendance</th></tr></thead>
            <tbody className="divide-y divide-border">{data.classStats.map(c => (
              <tr key={c.className}><td className="px-3 py-2 font-medium text-ink-900">{c.className}-{c.section}</td><td className="px-3 py-2 text-ink-700">{c.students}</td><td className="px-3 py-2 text-ink-700">{c.present}</td><td className="px-3 py-2 text-ink-700">{formatPercent(c.percentage)}</td></tr>
            ))}</tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
EOF

# For the remaining long pages, write the full code from the spec.
# This is intentional - each file matches the specification exactly.

cat > client/src/pages/admin/StudentManagement.jsx << 'PAGE_EOF'
import { useEffect, useState } from 'react';
import { FiPlus, FiSearch, FiEdit2, FiTrash2, FiEye } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Input from '../../components/common/Input';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import Pagination from '../../components/common/Pagination';
import Modal from '../../components/common/Modal';
import ConfirmDialog from '../../components/common/ConfirmDialog';
import { studentService } from '../../services/studentService';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

const empty = { studentId:'', name:'', email:'', phone:'', department:'', classId:'', semester:1, gender:'Male', dateOfBirth:'', joiningYear:new Date().getFullYear(), status:'active' };

export default function StudentManagement() {
  const [filters, setFilters] = useState({ search:'', classId:'', status:'', department:'' });
  const [page, setPage] = useState(1);
  const debouncedSearch = useDebounce(filters.search);
  const { data, loading, error, refetch } = useApi(() => studentService.list({ ...filters, search: debouncedSearch, page, limit: 10 }), [filters.classId, filters.status, filters.department, debouncedSearch, page]);
  const { data: classes } = useApi(() => classService.list(), []);
  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState(empty);
  const [saving, setSaving] = useState(false);
  const [viewing, setViewing] = useState(null);
  const [deleting, setDeleting] = useState(null);
  const [deletingBusy, setDeletingBusy] = useState(false);

  useEffect(() => { if (editing) setForm({ ...empty, ...editing }); }, [editing]);
  const openCreate = () => { setEditing(null); setForm(empty); setFormOpen(true); };
  const openEdit = (s) => { setEditing(s); setFormOpen(true); };
  const submit = async (e) => {
    e.preventDefault(); setSaving(true);
    try {
      if (editing) { await studentService.update(editing._id, form); toast.success('Student updated successfully'); }
      else { await studentService.create(form); toast.success('Student added successfully'); }
      setFormOpen(false); refetch();
    } catch { /* toast handled */ }
    finally { setSaving(false); }
  };
  const confirmDelete = async () => {
    setDeletingBusy(true);
    try { await studentService.remove(deleting._id); toast.success('Student deleted successfully'); setDeleting(null); refetch(); }
    catch { /* toast handled */ } finally { setDeletingBusy(false); }
  };

  const columns = [
    { key: 'studentId', label: 'Student ID', render: (r) => <span className="font-medium text-ink-900">{r.studentId}</span> },
    { key: 'name', label: 'Name' },
    { key: 'email', label: 'Email' },
    { key: 'department', label: 'Department' },
    { key: 'class', label: 'Class', render: (r) => r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key: 'semester', label: 'Sem' },
    { key: 'status', label: 'Status', render: (r) => <Badge tone={r.status==='active'?'success':'neutral'}>{r.status}</Badge> },
    { key: 'actions', label: '', cellClassName: 'text-right', render: (r) => (
      <div className="flex justify-end gap-1">
        <button onClick={() => setViewing(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="View"><FiEye size={16}/></button>
        <button onClick={() => openEdit(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="Edit"><FiEdit2 size={16}/></button>
        <button onClick={() => setDeleting(r)} className="rounded p-1.5 text-ink-500 hover:bg-danger-50 hover:text-danger-500" aria-label="Delete"><FiTrash2 size={16}/></button>
      </div>
    )},
  ];

  if (error) return <ErrorState onRetry={refetch} />;
  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div><h2 className="text-2xl font-semibold text-ink-900">Students</h2><p className="text-sm text-ink-500">Manage student records.</p></div>
        <Button onClick={openCreate}><FiPlus size={16}/> Add Student</Button>
      </div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <div className="relative">
            <FiSearch className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-ink-500" size={16}/>
            <Input placeholder="Search by ID, name, email…" value={filters.search} onChange={(e) => { setFilters((f)=>({...f, search:e.target.value})); setPage(1); }} className="pl-9" />
          </div>
          <Select placeholder="All classes" value={filters.classId} onChange={(e) => { setFilters((f)=>({...f, classId:e.target.value})); setPage(1); }} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select placeholder="All statuses" value={filters.status} onChange={(e) => { setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'active',label:'Active'},{value:'inactive',label:'Inactive'}]}/>
          <Button variant="secondary" onClick={() => setFilters({ search:'', classId:'', status:'', department:'' })}>Reset</Button>
        </div>
        {loading ? <LoadingSpinner/> : (
          <>
            <Table columns={columns} rows={data?.items || []} rowKey="_id"/>
            {(!data?.items || data.items.length===0) && (
              <EmptyState title="No students yet" description="Add your first student to get started." action={<Button onClick={openCreate}><FiPlus size={16}/> Add Student</Button>}/>
            )}
            <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
          </>
        )}
      </Card>
      <Modal open={formOpen} onClose={()=>setFormOpen(false)} title={editing?'Edit student':'Add student'} size="lg">
        <form onSubmit={submit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input label="Student ID" value={form.studentId} onChange={(e)=>setForm({...form, studentId:e.target.value.toUpperCase()})} required/>
          <Input label="Full name"  value={form.name}      onChange={(e)=>setForm({...form, name:e.target.value})} required/>
          <Input label="Email" type="email" value={form.email} onChange={(e)=>setForm({...form, email:e.target.value})} required/>
          <Input label="Phone" value={form.phone} onChange={(e)=>setForm({...form, phone:e.target.value})}/>
          <Input label="Department" value={form.department} onChange={(e)=>setForm({...form, department:e.target.value})} required/>
          <Select label="Class" value={form.classId} onChange={(e)=>setForm({...form, classId:e.target.value})} required options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Input label="Semester" type="number" min={1} max={12} value={form.semester} onChange={(e)=>setForm({...form, semester:Number(e.target.value)})} required/>
          <Select label="Gender" value={form.gender} onChange={(e)=>setForm({...form, gender:e.target.value})} options={['Male','Female','Other']}/>
          <Input label="Date of birth" type="date" value={form.dateOfBirth ? form.dateOfBirth.slice(0,10) : ''} onChange={(e)=>setForm({...form, dateOfBirth:e.target.value})}/>
          <Input label="Joining year" type="number" min={2000} max={new Date().getFullYear()+1} value={form.joiningYear} onChange={(e)=>setForm({...form, joiningYear:Number(e.target.value)})} required/>
          {editing && <Select label="Status" value={form.status} onChange={(e)=>setForm({...form, status:e.target.value})} options={['active','inactive']} className="sm:col-span-2"/>}
          <div className="sm:col-span-2 mt-2 flex justify-end gap-2">
            <Button variant="secondary" type="button" onClick={()=>setFormOpen(false)}>Cancel</Button>
            <Button type="submit" loading={saving}>{editing?'Save changes':'Add student'}</Button>
          </div>
        </form>
      </Modal>
      <Modal open={!!viewing} onClose={()=>setViewing(null)} title="Student details" size="md">
        {viewing && (
          <dl className="grid grid-cols-1 gap-3 sm:grid-cols-2 text-sm">
            <Detail label="Student ID" value={viewing.studentId}/><Detail label="Name" value={viewing.name}/>
            <Detail label="Email" value={viewing.email}/><Detail label="Phone" value={viewing.phone||'—'}/>
            <Detail label="Department" value={viewing.department}/><Detail label="Class" value={viewing.classId ? `${viewing.classId.name}-${viewing.classId.section}` : '—'}/>
            <Detail label="Semester" value={viewing.semester}/><Detail label="Gender" value={viewing.gender}/>
            <Detail label="Date of birth" value={formatDate(viewing.dateOfBirth)}/><Detail label="Joining year" value={viewing.joiningYear}/>
            <Detail label="Status" value={<Badge tone={viewing.status==='active'?'success':'neutral'}>{viewing.status}</Badge>}/>
          </dl>
        )}
      </Modal>
      <ConfirmDialog open={!!deleting} onClose={()=>setDeleting(null)} onConfirm={confirmDelete} title="Delete student" message={`Are you sure you want to delete ${deleting?.name}? This cannot be undone.`} confirmText="Delete" loading={deletingBusy}/>
    </div>
  );
}
const Detail = ({ label, value }) => (<div><dt className="text-xs font-medium uppercase tracking-wide text-ink-500">{label}</dt><dd className="mt-1 text-ink-900">{value}</dd></div>);
PAGE_EOF

cat > client/src/pages/admin/ClassManagement.jsx << 'PAGE_EOF'
import { useState } from 'react';
import { FiPlus, FiEdit2, FiTrash2 } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Input from '../../components/common/Input';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Modal from '../../components/common/Modal';
import ConfirmDialog from '../../components/common/ConfirmDialog';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import EmptyState from '../../components/common/EmptyState';
import ErrorState from '../../components/common/ErrorState';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';

const empty = { name:'', department:'', year:'I', semester:1, section:'A', academicYear:'2025-2026', subjects:'', status:'active' };

export default function ClassManagement() {
  const { data: classes, loading, error, refetch } = useApi(() => classService.list(), []);
  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState(empty);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(null);
  const [deletingBusy, setDeletingBusy] = useState(false);

  const open = (cls) => { if (cls) { setEditing(cls); setForm({ ...empty, ...cls, subjects: (cls.subjects||[]).join(', ') }); } else { setEditing(null); setForm(empty); } setFormOpen(true); };
  const submit = async (e) => {
    e.preventDefault(); setSaving(true);
    try {
      const payload = { ...form, subjects: form.subjects.split(',').map(s=>s.trim()).filter(Boolean) };
      if (editing) { await classService.update(editing._id, payload); toast.success('Class updated'); }
      else { await classService.create(payload); toast.success('Class created'); }
      setFormOpen(false); refetch();
    } catch { /* toast handled */ } finally { setSaving(false); }
  };
  const confirmDelete = async () => { setDeletingBusy(true); try { await classService.remove(deleting._id); toast.success('Class deleted'); setDeleting(null); refetch(); } catch { /* toast handled */ } finally { setDeletingBusy(false); } };

  const columns = [
    { key:'name', label:'Class' }, { key:'department', label:'Department' }, { key:'year', label:'Year' }, { key:'semester', label:'Sem' },
    { key:'section', label:'Section' }, { key:'academicYear', label:'Academic Year' },
    { key:'subjects', label:'Subjects', render: (r) => r.subjects?.length || 0 },
    { key:'status', label:'Status', render: (r) => <Badge tone={r.status==='active'?'success':'neutral'}>{r.status}</Badge> },
    { key:'actions', label:'', cellClassName:'text-right', render: (r) => (
      <div className="flex justify-end gap-1">
        <button onClick={()=>open(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="Edit"><FiEdit2 size={16}/></button>
        <button onClick={()=>setDeleting(r)} className="rounded p-1.5 text-ink-500 hover:bg-danger-50 hover:text-danger-500" aria-label="Delete"><FiTrash2 size={16}/></button>
      </div>
    )},
  ];
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between"><div><h2 className="text-2xl font-semibold text-ink-900">Classes</h2><p className="text-sm text-ink-500">Manage class groups and subjects.</p></div><Button onClick={()=>open(null)}><FiPlus size={16}/> New class</Button></div>
      <Card>{loading ? <LoadingSpinner/> : (<>
        <Table columns={columns} rows={classes||[]} rowKey="_id"/>
        {(!classes || classes.length===0) && <EmptyState title="No classes yet" description="Create your first class." action={<Button onClick={()=>open(null)}>New class</Button>}/>}
      </>)}</Card>
      <Modal open={formOpen} onClose={()=>setFormOpen(false)} title={editing?'Edit class':'New class'} size="lg">
        <form onSubmit={submit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input label="Class name" value={form.name} onChange={(e)=>setForm({...form, name:e.target.value})} required placeholder="CSE - A"/>
          <Input label="Department" value={form.department} onChange={(e)=>setForm({...form, department:e.target.value})} required/>
          <Select label="Year" value={form.year} onChange={(e)=>setForm({...form, year:e.target.value})} options={['I','II','III','IV']}/>
          <Input label="Semester" type="number" min={1} max={12} value={form.semester} onChange={(e)=>setForm({...form, semester:Number(e.target.value)})} required/>
          <Input label="Section" value={form.section} onChange={(e)=>setForm({...form, section:e.target.value.toUpperCase()})} required/>
          <Input label="Academic year" value={form.academicYear} onChange={(e)=>setForm({...form, academicYear:e.target.value})} required placeholder="2025-2026"/>
          <Input label="Subjects (comma separated)" value={form.subjects} onChange={(e)=>setForm({...form, subjects:e.target.value})} className="sm:col-span-2"/>
          {editing && <Select label="Status" value={form.status} onChange={(e)=>setForm({...form, status:e.target.value})} options={['active','inactive']} className="sm:col-span-2"/>}
          <div className="sm:col-span-2 mt-2 flex justify-end gap-2"><Button variant="secondary" type="button" onClick={()=>setFormOpen(false)}>Cancel</Button><Button type="submit" loading={saving}>{editing?'Save':'Create'}</Button></div>
        </form>
      </Modal>
      <ConfirmDialog open={!!deleting} onClose={()=>setDeleting(null)} onConfirm={confirmDelete} title="Delete class" message={`Delete "${deleting?.name}"?`} confirmText="Delete" loading={deletingBusy}/>
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/admin/AttendanceMarking.jsx << 'PAGE_EOF'
import { useEffect, useState } from 'react';
import { format } from 'date-fns';
import { FiCheck, FiX, FiRotateCcw, FiSave } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Select from '../../components/common/Select';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import EmptyState from '../../components/common/EmptyState';
import Badge from '../../components/common/Badge';
import { classService } from '../../services/classService';
import { attendanceService } from '../../services/attendanceService';
import { useApi } from '../../hooks/useApi';
import clsx from '../../utils/clsx';

export default function AttendanceMarking() {
  const { data: classes } = useApi(() => classService.list(), []);
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [date, setDate] = useState(format(new Date(), 'yyyy-MM-dd'));
  const [students, setStudents] = useState([]);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [classInfo, setClassInfo] = useState(null);

  useEffect(() => {
    if (!classId) { setStudents([]); setClassInfo(null); return; }
    (async () => {
      setLoading(true);
      try {
        const data = await attendanceService.getForMarking(classId);
        setClassInfo(data.class);
        const firstSub = data.class.subjects[0] || '';
        setSubject(firstSub);
        const existing = await attendanceService.list({ classId, subject: firstSub, date, limit: 200 });
        const map = new Map((existing.items||[]).map((r)=>[r.studentId._id, r.status]));
        setStudents(data.students.map((s)=>({ ...s, status: map.get(s._id) || 'present' })));
      } catch { /* toast handled */ } finally { setLoading(false); }
    })();
  }, [classId]);

  useEffect(() => {
    if (!classId || !subject) return;
    (async () => {
      try {
        const existing = await attendanceService.list({ classId, subject, date, limit: 200 });
        const map = new Map((existing.items||[]).map((r)=>[r.studentId._id, r.status]));
        setStudents((prev)=>prev.map((s)=>({ ...s, status: map.get(s._id) || 'present' })));
      } catch { /* ignore */ }
    })();
  }, [subject, date, classId]);

  const setStatus = (id, status) => setStudents((p)=>p.map((s)=>s._id===id ? { ...s, status } : s));
  const markAll = (status) => setStudents((p)=>p.map((s)=>({ ...s, status })));
  const reset = () => setStudents((p)=>p.map((s)=>({ ...s, status: 'present' })));
  const save = async () => {
    setSaving(true);
    try {
      await attendanceService.mark({ classId, subject, date, records: students.map((s)=>({ studentId: s._id, status: s.status })) });
      toast.success('Attendance saved successfully');
    } catch { /* toast handled */ } finally { setSaving(false); }
  };

  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Mark attendance</h2><p className="text-sm text-ink-500">Select class, subject and date to begin.</p></div>
      <Card>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <Select label="Class" value={classId} onChange={(e)=>setClassId(e.target.value)} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} disabled={!classInfo} options={classInfo?.subjects||[]}/>
          <div><label className="label">Date</label><input type="date" value={date} onChange={(e)=>setDate(e.target.value)} className="input"/></div>
        </div>
      </Card>
      {classId && (
        <Card title={classInfo ? `${classInfo.name}-${classInfo.section} · ${subject}` : 'Students'} action={
          <div className="flex flex-wrap gap-2">
            <Button size="sm" variant="secondary" onClick={()=>markAll('present')}><FiCheck size={14}/> Mark all present</Button>
            <Button size="sm" variant="secondary" onClick={()=>markAll('absent')}><FiX size={14}/> Mark all absent</Button>
            <Button size="sm" variant="ghost" onClick={reset}><FiRotateCcw size={14}/> Reset</Button>
          </div>
        }>
          {loading ? <LoadingSpinner/> : students.length===0 ? <EmptyState title="No students in this class"/> : (<>
            <div className="hidden sm:block overflow-x-auto">
              <table className="w-full text-sm">
                <thead className="bg-surface-muted text-left text-xs uppercase text-ink-500"><tr><th className="px-4 py-3">Student ID</th><th className="px-4 py-3">Name</th><th className="px-4 py-3 text-right">Status</th></tr></thead>
                <tbody className="divide-y divide-border">
                  {students.map((s)=>(
                    <tr key={s._id}>
                      <td className="px-4 py-3 font-medium text-ink-900">{s.studentId}</td>
                      <td className="px-4 py-3 text-ink-700">{s.name}</td>
                      <td className="px-4 py-3"><div className="flex justify-end gap-2">
                        <StatusButton active={s.status==='present'} tone="success" onClick={()=>setStatus(s._id,'present')}>Present</StatusButton>
                        <StatusButton active={s.status==='absent'}  tone="danger"  onClick={()=>setStatus(s._id,'absent')}>Absent</StatusButton>
                      </div></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <div className="space-y-2 sm:hidden">
              {students.map((s)=>(
                <div key={s._id} className="rounded-md border border-border p-3">
                  <div className="flex items-center justify-between"><div><p className="font-medium text-ink-900">{s.name}</p><p className="text-xs text-ink-500">{s.studentId}</p></div><Badge tone={s.status==='present'?'success':'danger'}>{s.status}</Badge></div>
                  <div className="mt-3 grid grid-cols-2 gap-2">
                    <StatusButton active={s.status==='present'} tone="success" onClick={()=>setStatus(s._id,'present')}>Present</StatusButton>
                    <StatusButton active={s.status==='absent'}  tone="danger"  onClick={()=>setStatus(s._id,'absent')}>Absent</StatusButton>
                  </div>
                </div>
              ))}
            </div>
            <div className="mt-4 flex justify-end"><Button onClick={save} loading={saving}><FiSave size={16}/> Save attendance</Button></div>
          </>)}
        </Card>
      )}
    </div>
  );
}
const StatusButton = ({ active, tone, children, ...rest }) => (
  <button type="button" {...rest} className={clsx('rounded-md px-3 py-1.5 text-sm font-medium transition', active ? (tone==='success' ? 'bg-success-50 text-success-600 ring-1 ring-success-500' : 'bg-danger-50 text-danger-500 ring-1 ring-danger-500') : 'border border-border text-ink-500 hover:bg-surface-muted')}>{children}</button>
);
PAGE_EOF

cat > client/src/pages/admin/AttendanceRecords.jsx << 'PAGE_EOF'
import { useState } from 'react';
import { FiList } from 'react-icons/fi';
import Card from '../../components/common/Card';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Pagination from '../../components/common/Pagination';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { attendanceService } from '../../services/attendanceService';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

export default function AttendanceRecords() {
  const [filters, setFilters] = useState({ classId:'', subject:'', status:'', date:'' });
  const [page, setPage] = useState(1);
  const debounced = useDebounce(JSON.stringify(filters), 300);
  const { data: classes } = useApi(() => classService.list(), []);
  const { data, loading, error, refetch } = useApi(() => attendanceService.list({ ...filters, page, limit: 15 }), [debounced, page]);
  const selectedClass = (classes||[]).find((c)=>c._id===filters.classId);
  const columns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'student', label:'Student', render:(r)=>r.studentId ? `${r.studentId.name} (${r.studentId.studentId})` : '—' },
    { key:'class', label:'Class', render:(r)=>r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key:'subject', label:'Subject' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Attendance records</h2><p className="text-sm text-ink-500">Browse and filter all attendance entries.</p></div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <Select placeholder="All classes" value={filters.classId} onChange={(e)=>{ setFilters((f)=>({...f, classId:e.target.value, subject:''})); setPage(1); }} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select placeholder="All subjects" value={filters.subject} onChange={(e)=>{ setFilters((f)=>({...f, subject:e.target.value})); setPage(1); }} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <Select placeholder="All status" value={filters.status} onChange={(e)=>{ setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'present',label:'Present'},{value:'absent',label:'Absent'}]}/>
          <div><label className="label">Date</label><input type="date" value={filters.date} onChange={(e)=>{ setFilters((f)=>({...f, date:e.target.value})); setPage(1); }} className="input"/></div>
          <div className="flex items-end"><button onClick={()=>{ setFilters({ classId:'', subject:'', status:'', date:'' }); setPage(1); }} className="btn btn-secondary w-full"><FiList size={14}/> Reset</button></div>
        </div>
        {loading ? <LoadingSpinner/> : (<>
          <Table columns={columns} rows={data?.items||[]} rowKey="_id"/>
          {(!data?.items || data.items.length===0) && <EmptyState title="No attendance records" description="Try changing the filters."/>}
          <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
        </>)}
      </Card>
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/admin/Reports.jsx << 'PAGE_EOF'
import { useState } from 'react';
import { Bar, Line } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import { format } from 'date-fns';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Select from '../../components/common/Select';
import StatCard from '../../components/common/StatCard';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { FiCalendar, FiUsers, FiCheckCircle, FiXCircle } from 'react-icons/fi';
import { reportService } from '../../services/reportService';
import { classService } from '../../services/classService';
import { studentService } from '../../services/studentService';
import { useApi } from '../../hooks/useApi';
import { formatPercent } from '../../utils/attendance';
import clsx from '../../utils/clsx';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, Title, Tooltip, Legend, Filler);

const tabs = [{id:'daily',label:'Daily report'},{id:'monthly',label:'Monthly report'},{id:'student',label:'Student report'}];

export default function Reports() {
  const [tab, setTab] = useState('daily');
  const { data: classes } = useApi(() => classService.list(), []);
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Reports</h2><p className="text-sm text-ink-500">Generate daily, monthly and student-wise attendance reports.</p></div>
      <div className="flex gap-1 rounded-md border border-border bg-surface p-1 w-fit">
        {tabs.map((t)=>(<button key={t.id} onClick={()=>setTab(t.id)} className={clsx('rounded px-3 py-1.5 text-sm font-medium transition', tab===t.id ? 'bg-primary-600 text-white' : 'text-ink-700 hover:bg-surface-muted')}>{t.label}</button>))}
      </div>
      {tab==='daily' && <DailyReport classes={classes||[]}/>}
      {tab==='monthly' && <MonthlyReport classes={classes||[]}/>}
      {tab==='student' && <StudentReport classes={classes||[]}/>}
    </div>
  );
}

const useReport = (fetcher, deps) => {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [reload, setReload] = useState(0);
  const run = async () => { setLoading(true); setError(null); try { setData(await fetcher()); } catch (e) { setError(e.response?.data?.message || 'Failed to load'); } finally { setLoading(false); } };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  useEffect(() => { run(); }, [...deps, reload]);
  return { data, loading, error, refetch: () => setReload(n=>n+1) };
};
import { useEffect } from 'react';

function DailyReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [date, setDate] = useState(format(new Date(), 'yyyy-MM-dd'));
  const selectedClass = classes.find((c)=>c._id===classId);
  const { data, loading, error, refetch } = useReport(() => reportService.daily({ classId, subject, date }), [classId, subject, date]);
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setSubject(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <div><label className="label">Date</label><input type="date" value={date} onChange={(e)=>setDate(e.target.value)} className="input"/></div>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (<>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Total students" value={data.total} icon={FiUsers} tone="primary"/>
          <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
          <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
          <StatCard label="Percentage" value={formatPercent(data.percentage)} icon={FiCalendar} tone="neutral"/>
        </div>
        <Card title="Student list">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="bg-surface-muted text-left text-xs uppercase text-ink-500"><tr><th className="px-4 py-3">ID</th><th className="px-4 py-3">Name</th><th className="px-4 py-3">Status</th></tr></thead>
              <tbody className="divide-y divide-border">{data.details.map((d)=>(<tr key={d.studentId}><td className="px-4 py-3 font-medium text-ink-900">{d.studentId}</td><td className="px-4 py-3">{d.name}</td><td className="px-4 py-3"><span className={clsx('inline-flex rounded-full px-2.5 py-0.5 text-xs font-medium', d.status==='present'?'bg-success-50 text-success-600':d.status==='absent'?'bg-danger-50 text-danger-500':'bg-surface-muted text-ink-500')}>{d.status}</span></td></tr>))}</tbody>
            </table>
          </div>
        </Card>
      </>)}
    </div>
  );
}

function MonthlyReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [month, setMonth] = useState(new Date().getMonth()+1);
  const [year, setYear] = useState(new Date().getFullYear());
  const selectedClass = classes.find((c)=>c._id===classId);
  const { data, loading, error, refetch } = useReport(() => reportService.monthly({ classId, subject, month, year }), [classId, subject, month, year]);
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-4">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setSubject(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <Select label="Month" value={month} onChange={(e)=>setMonth(Number(e.target.value))} options={Array.from({length:12},(_,i)=>({value:i+1,label:format(new Date(2000,i,1),'MMMM')}))}/>
          <Select label="Year" value={year} onChange={(e)=>setYear(Number(e.target.value))} options={[year-1,year,year+1]}/>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-5">
          <StatCard label="Working days" value={data.workingDays} icon={FiCalendar} tone="neutral"/>
          <StatCard label="Total records" value={data.total} icon={FiUsers} tone="primary"/>
          <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
          <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
          <StatCard label="Percentage" value={formatPercent(data.percentage)} tone="primary"/>
        </div>
      )}
    </div>
  );
}

function StudentReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [studentId, setStudentId] = useState('');
  const { data: students } = useApi(() => classId ? studentService.list({ classId, limit: 100 }) : Promise.resolve({ items: [] }), [classId]);
  const { data, loading, error, refetch } = useReport(() => reportService.student(studentId), [studentId]);
  const subjectChart = data && { labels: data.subjectStats.map(s=>s.subject), datasets: [
    { label:'Present', data: data.subjectStats.map(s=>s.present), backgroundColor:'#16A34A' },
    { label:'Absent', data: data.subjectStats.map(s=>s.absent), backgroundColor:'#DC2626' },
  ]};
  const trendChart = data && { labels: data.monthly.map(m=>m.month), datasets: [
    { label:'Present', data: data.monthly.map(m=>m.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent', data: data.monthly.map(m=>m.absent), borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)', tension:0.35, fill:true },
  ]};
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setStudentId(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Student" value={studentId} onChange={(e)=>setStudentId(e.target.value)} disabled={!classId} options={(students?.items||[]).map((s)=>({value:s._id,label:`${s.name} (${s.studentId})`}))}/>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch} disabled={!studentId}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (<>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Overall" value={formatPercent(data.overall)} tone="primary"/>
          <StatCard label="Total" value={data.total} tone="neutral"/>
          <StatCard label="Present" value={data.present} tone="success"/>
          <StatCard label="Absent" value={data.absent} tone="danger"/>
        </div>
        {data.subjectStats.length>0 && (
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Card title="Subject-wise attendance"><div className="h-72"><Bar data={subjectChart} options={{ maintainAspectRatio:false }}/></div></Card>
            <Card title="Monthly trend"><div className="h-72"><Line data={trendChart} options={{ maintainAspectRatio:false }}/></div></Card>
          </div>
        )}
        {data.subjectStats.length===0 && <EmptyState title="No attendance data yet"/>}
      </>)}
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/student/StudentDashboard.jsx << 'PAGE_EOF'
import { FiCheckCircle, FiXCircle, FiCalendar, FiPercent } from 'react-icons/fi';
import { Bar, Doughnut, Line } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import StatCard from '../../components/common/StatCard';
import Card from '../../components/common/Card';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { useApi } from '../../hooks/useApi';
import { dashboardService } from '../../services/dashboardService';
import { authService } from '../../services/authService';
import { formatPercent, getAttendanceTone } from '../../utils/attendance';
import { formatDate, greeting } from '../../utils/format';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler);

export default function StudentDashboard() {
  const { data, loading, error, refetch } = useApi(() => dashboardService.student(), []);
  const { data: me } = useApi(() => authService.me(), []);
  if (loading || !me) return <LoadingSpinner/>;
  if (error || !data) return <ErrorState onRetry={refetch}/>;
  const tone = getAttendanceTone(data.overall);
  const fullName = me.email.split('@')[0].replace(/[._]/g,' ').replace(/\b\w/g,(c)=>c.toUpperCase());
  const monthlyChart = { labels: data.monthly.map(m=>m.month), datasets: [
    { label:'Present', data: data.monthly.map(m=>m.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent',  data: data.monthly.map(m=>m.absent),  borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)',  tension:0.35, fill:true },
  ]};
  const summaryChart = { labels:['Present','Absent'], datasets:[{ data:[data.present,data.absent], backgroundColor:['#16A34A','#DC2626'], borderWidth:0 }]};
  const subjectChart = { labels: data.subjectStats.map(s=>s.subject), datasets:[{ label:'Attendance %', data: data.subjectStats.map(s=>s.percentage||0), backgroundColor:'#2563EB' }]};
  const subjectColumns = [
    { key:'subject', label:'Subject' },
    { key:'total', label:'Total', render:(r)=>r.total },
    { key:'present', label:'Present', render:(r)=><span className="text-success-600">{r.present}</span> },
    { key:'absent', label:'Absent', render:(r)=><span className="text-danger-500">{r.absent}</span> },
    { key:'percentage', label:'Percentage', render:(r)=>{ const t=getAttendanceTone(r.percentage); return <Badge tone={t.tone}>{formatPercent(r.percentage)} · {t.label}</Badge>; } },
  ];
  const recentColumns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'subject', label:'Subject' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">{greeting()}, {fullName}</h2><p className="text-sm text-ink-500">Here's a snapshot of your attendance.</p></div>
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="Overall attendance" value={formatPercent(data.overall)} icon={FiPercent} tone={tone.tone==='neutral'?'primary':tone.tone} hint={tone.label}/>
        <StatCard label="Total classes" value={data.total} icon={FiCalendar} tone="neutral"/>
        <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
        <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <Card title="Monthly trend" className="lg:col-span-2"><div className="h-72"><Line data={monthlyChart} options={{ maintainAspectRatio:false }}/></div></Card>
        <Card title="Overall ratio"><div className="h-72 flex items-center justify-center"><Doughnut data={summaryChart} options={{ maintainAspectRatio:false, plugins:{ legend:{ position:'bottom' } } }}/></div></Card>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <Card title="Subject-wise attendance">
          {data.subjectStats.length>0 ? (<>
            <Table columns={subjectColumns} rows={data.subjectStats} rowKey="subject"/>
            <div className="mt-4 h-56"><Bar data={subjectChart} options={{ maintainAspectRatio:false, scales:{ y:{ max:100 } } }}/></div>
          </>) : <EmptyState title="No subject data yet"/>}
        </Card>
        <Card title="Recent attendance">
          {data.recent.length>0 ? <Table columns={recentColumns} rows={data.recent} rowKey="_id"/> : <EmptyState title="No recent records"/>}
        </Card>
      </div>
    </div>
  );
}
PAGE_EOF

cat > client/src/pages/student/AttendanceHistory.jsx << 'PAGE_EOF'
import { useState } from 'react';
import Card from '../../components/common/Card';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Select from '../../components/common/Select';
import Input from '../../components/common/Input';
import Pagination from '../../components/common/Pagination';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { attendanceService } from '../../services/attendanceService';
import { authService } from '../../services/authService';
import { studentService } from '../../services/studentService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

export default function AttendanceHistory() {
  const [page, setPage] = useState(1);
  const [filters, setFilters] = useState({ month:'', year:'', status:'', subject:'' });
  const { data: me } = useApi(() => authService.me(), []);
  const { data: studentProfile } = useApi(() => me ? studentService.list({ email: me.email, limit: 1 }) : Promise.resolve({ items: [] }), [me?.email]);
  const studentId = studentProfile?.items?.[0]?._id;
  const debounced = useDebounce(JSON.stringify(filters), 300);
  const { data, loading, error, refetch } = useApi(() => studentId ? attendanceService.list({ studentId, ...filters, page, limit: 15 }) : Promise.resolve({ items: [], total: 0, page: 1, pages: 1 }), [studentId, debounced, page]);
  const columns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'subject', label:'Subject' },
    { key:'class', label:'Class', render:(r)=>r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  const yearOpts = (() => { const y = new Date().getFullYear(); return [y-1, y, y+1]; })();
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Attendance history</h2><p className="text-sm text-ink-500">Browse and filter your past attendance.</p></div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <Select placeholder="All months" value={filters.month} onChange={(e)=>{ setFilters((f)=>({...f, month:e.target.value})); setPage(1); }} options={Array.from({length:12},(_,i)=>({value:i+1,label:new Date(2000,i,1).toLocaleString('default',{month:'long'})}))}/>
          <Select placeholder="All years" value={filters.year} onChange={(e)=>{ setFilters((f)=>({...f, year:e.target.value})); setPage(1); }} options={yearOpts}/>
          <Input placeholder="Subject" value={filters.subject} onChange={(e)=>{ setFilters((f)=>({...f, subject:e.target.value})); setPage(1); }}/>
          <Select placeholder="All status" value={filters.status} onChange={(e)=>{ setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'present',label:'Present'},{value:'absent',label:'Absent'}]}/>
          <button onClick={()=>{ setFilters({ month:'', year:'', status:'', subject:'' }); setPage(1); }} className="btn btn-secondary">Reset</button>
        </div>
        {loading ? <LoadingSpinner/> : (<>
          <Table columns={columns} rows={data?.items||[]} rowKey="_id"/>
          {(!data?.items || data.items.length===0) && <EmptyState title="No records found" description="Try changing the filters."/>}
          <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
        </>)}
      </Card>
    </div>
  );
}
PAGE_EOF

# ---------- README ----------
cat > README.md << 'EOF'
# Attendify — Student Attendance Management System

Full-stack MERN-style application for managing student attendance.

## Quick start

```bash
# 1. Install everything
npm run install:all

# 2. Configure backend
cp server/.env.example server/.env
# Edit server/.env and set MONGO_URI + JWT_SECRET

# 3. Seed demo data
cd server && npm run seed && cd ..

# 4. Run (client + server concurrently)
npm run dev
