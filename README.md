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
