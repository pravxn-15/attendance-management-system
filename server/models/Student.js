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
