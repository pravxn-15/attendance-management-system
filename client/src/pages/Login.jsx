import { useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import toast from 'react-hot-toast';
import { useAuth } from '../context/AuthContext';
import Input from '../components/common/Input';
import Button from '../components/common/Button';
export default function Login() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [busy, setBusy] = useState(false);
  const { register, handleSubmit, formState:{ errors }, setValue } = useForm();
  const onSubmit = async (d) => {
    setBusy(true);
    try {
      const u = await login(d);
      toast.success(`Welcome, ${u.email}`);
      const dest = location.state?.from?.pathname || (u.role==='admin' ? '/admin' : '/student');
      navigate(dest, { replace: true });
    } catch { /* toast handled */ }
    finally { setBusy(false); }
  };
  const quick = (e) => { setValue('email', e); setValue('password', e==='admin@example.com' ? 'admin123' : 'student123'); };
  return (
    <div>
      <h1 className="text-2xl font-semibold text-ink-900">Sign in</h1>
      <p className="mt-1 text-sm text-ink-500">Access your attendance dashboard.</p>
      <form onSubmit={handleSubmit(onSubmit)} className="mt-6 space-y-4">
        <Input label="Email" type="email" autoComplete="email" placeholder="you@example.com" {...register('email',{required:'Email is required'})} error={errors.email?.message} />
        <Input label="Password" type="password" autoComplete="current-password" placeholder="••••••••" {...register('password',{required:'Password is required'})} error={errors.password?.message} />
        <Button type="submit" loading={busy} className="w-full">Sign in</Button>
      </form>
      <div className="mt-6 rounded-md border border-dashed border-border p-3 text-xs text-ink-500">
        <p className="mb-2 font-medium text-ink-700">Demo accounts</p>
        <div className="flex flex-wrap gap-2">
          <button type="button" onClick={() => quick('admin@example.com')} className="rounded bg-surface-muted px-2 py-1 hover:bg-primary-50 hover:text-primary-600">Admin</button>
          <button type="button" onClick={() => quick('aarav@example.com')} className="rounded bg-surface-muted px-2 py-1 hover:bg-primary-50 hover:text-primary-600">Student</button>
        </div>
      </div>
    </div>
  );
}
