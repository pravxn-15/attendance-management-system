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
