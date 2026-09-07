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
