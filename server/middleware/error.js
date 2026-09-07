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
