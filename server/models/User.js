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
