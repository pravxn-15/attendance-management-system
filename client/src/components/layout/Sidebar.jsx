import { NavLink, useNavigate } from 'react-router-dom';
import { FiGrid, FiClipboard, FiUsers, FiBookOpen, FiPieChart, FiUser, FiLogOut } from 'react-icons/fi';
import { useAuth } from '../../context/AuthContext';
import clsx from '../../utils/clsx';

const items = {
  admin: [
    { to: '/admin',            label: 'Dashboard',  icon: FiGrid,      end: true },
    { to: '/admin/attendance', label: 'Attendance', icon: FiClipboard, end: false },
    { to: '/admin/students',   label: 'Students',   icon: FiUsers,     end: false },
    { to: '/admin/classes',    label: 'Classes',    icon: FiBookOpen,  end: false },
    { to: '/admin/reports',    label: 'Reports',    icon: FiPieChart,  end: false },
    { to: '/admin/profile',    label: 'Profile',    icon: FiUser,      end: false },
  ],
  student: [
    { to: '/student',          label: 'Dashboard',  icon: FiGrid,      end: true },
    { to: '/student/history',  label: 'History',    icon: FiClipboard, end: false },
    { to: '/student/profile',  label: 'Profile',    icon: FiUser,      end: false },
  ],
};

export default function Sidebar({ onNavigate }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const links = items[user?.role] || [];
  const out = () => { logout(); navigate('/login'); };
  return (
    <div className="flex h-full flex-col">
      <div className="flex h-16 items-center border-b border-border px-5">
        <div className="flex items-center gap-2">
          <div className="flex h-8 w-8 items-center justify-center rounded-md bg-primary-600 text-sm font-bold text-white">A</div>
          <span className="text-base font-semibold text-ink-900">Attendify</span>
        </div>
      </div>
      <nav className="flex-1 space-y-1 p-3">
        {links.map((l) => (
          <NavLink key={l.to} to={l.to} end={l.end} onClick={onNavigate}
            className={({ isActive }) => clsx('flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition', isActive ? 'bg-primary-50 text-primary-600' : 'text-ink-700 hover:bg-surface-muted')}>
            <l.icon size={18} />{l.label}
          </NavLink>
        ))}
      </nav>
      <div className="border-t border-border p-3">
        <div className="mb-2 rounded-md p-2">
          <p className="truncate text-sm font-medium text-ink-900">{user?.email}</p>
          <p className="text-xs capitalize text-ink-500">{user?.role}</p>
        </div>
        <button onClick={out} className="flex w-full items-center gap-3 rounded-md px-3 py-2 text-sm font-medium text-ink-700 hover:bg-surface-muted"><FiLogOut size={18}/> Logout</button>
      </div>
    </div>
  );
}
