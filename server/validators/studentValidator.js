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
