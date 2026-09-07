import { useLocation } from 'react-router-dom';
import { FiMenu, FiBell } from 'react-icons/fi';
import { useAuth } from '../../context/AuthContext';
const T = {
  '/admin':'Dashboard','/admin/attendance':'Attendance','/admin/students':'Students','/admin/classes':'Classes','/admin/reports':'Reports','/admin/profile':'Profile','/admin/attendance/records':'Records',
  '/student':'Dashboard','/student/history':'Attendance History','/student/profile':'Profile',
};
export default function Topbar({ onMenuClick }) {
  const { user } = useAuth();
  const { pathname } = useLocation();
  const title = T[pathname] || 'Dashboard';
  return (
    <header className="sticky top-0 z-30 flex h-16 items-center justify-between border-b border-border bg-surface px-4 md:px-6">
      <div className="flex items-center gap-3">
        <button onClick={onMenuClick} className="rounded-md p-2 text-ink-700 hover:bg-surface-muted lg:hidden" aria-label="Open menu"><FiMenu size={20} /></button>
        <div><p className="text-xs text-ink-500">Welcome back</p><h1 className="text-base font-semibold text-ink-900">{title}</h1></div>
      </div>
      <div className="flex items-center gap-2">
        <button className="rounded-md p-2 text-ink-700 hover:bg-surface-muted" aria-label="Notifications"><FiBell size={18} /></button>
        <div className="flex h-9 w-9 items-center justify-center rounded-full bg-primary-50 text-sm font-semibold text-primary-600">{user?.email?.[0]?.toUpperCase() || 'U'}</div>
      </div>
    </header>
  );
}
