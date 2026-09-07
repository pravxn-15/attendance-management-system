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
