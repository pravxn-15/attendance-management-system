const { body } = require('express-validator');
exports.attendanceValidator = [
  body('classId').isMongoId().withMessage('Valid class is required'),
  body('subject').trim().notEmpty().withMessage('Subject is required'),
  body('date').isISO8601().withMessage('Valid date is required'),
  body('records').isArray({ min: 1 }).withMessage('At least one attendance record is required'),
  body('records.*.studentId').isMongoId().withMessage('Valid student ID is required'),
  body('records.*.status').isIn(['present','absent']).withMessage('Status must be present or absent'),
];
