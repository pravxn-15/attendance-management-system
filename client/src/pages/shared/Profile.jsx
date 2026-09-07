import { useNavigate } from 'react-router-dom';
import { FiLogOut } from 'react-icons/fi';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Badge from '../../components/common/Badge';
import { useAuth } from '../../context/AuthContext';
export default function Profile() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const out = () => { logout(); navigate('/login'); };
  return (
    <div className="space-y-6">
      <h2 className="text-2xl font-semibold text-ink-900">Profile</h2>
      <Card>
        <div className="flex items-center gap-4">
          <div className="flex h-16 w-16 items-center justify-center rounded-full bg-primary-50 text-xl font-semibold text-primary-600">{user?.email?.[0]?.toUpperCase()}</div>
          <div>
            <p className="text-base font-semibold text-ink-900">{user?.email}</p>
            <Badge tone={user?.role==='admin'?'primary':'neutral'} className="mt-1 capitalize">{user?.role}</Badge>
          </div>
        </div>
      </Card>
      <Card title="Account actions"><Button variant="danger" onClick={out}><FiLogOut size={16}/> Log out</Button></Card>
    </div>
  );
}
