import { Outlet, Link } from 'react-router-dom';
export default function AuthLayout() {
  return (
    <div className="flex min-h-screen items-center justify-center bg-surface-muted p-4">
      <div className="w-full max-w-md">
        <Link to="/" className="mb-8 flex items-center justify-center gap-2">
          <div className="flex h-10 w-10 items-center justify-center rounded-md bg-primary-600 text-base font-bold text-white">A</div>
          <span className="text-xl font-semibold text-ink-900">Attendify</span>
        </Link>
        <div className="card p-6 sm:p-8"><Outlet /></div>
      </div>
    </div>
  );
}
