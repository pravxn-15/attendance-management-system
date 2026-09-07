import clsx from '../../utils/clsx';
const T = { primary:'bg-primary-50 text-primary-600', success:'bg-success-50 text-success-600', warning:'bg-warning-50 text-warning-600', danger:'bg-danger-50 text-danger-500', neutral:'bg-surface-muted text-ink-700' };
export default function StatCard({ label, value, icon: Icon, tone='primary', hint }) {
  return (
    <div className="card p-5">
      <div className="flex items-start justify-between">
        <div>
          <p className="text-xs font-medium uppercase tracking-wide text-ink-500">{label}</p>
          <p className="mt-2 text-2xl font-semibold text-ink-900">{value}</p>
          {hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
        </div>
        {Icon && <div className={clsx('rounded-md p-2', T[tone])}><Icon size={20} /></div>}
      </div>
    </div>
  );
}
