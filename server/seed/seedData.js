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
