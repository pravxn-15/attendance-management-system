import clsx from '../../utils/clsx';
const T = { success:'bg-success-50 text-success-600', warning:'bg-warning-50 text-warning-600', danger:'bg-danger-50 text-danger-500', primary:'bg-primary-50 text-primary-600', neutral:'bg-surface-muted text-ink-700' };
export default function Badge({ children, tone='neutral', className, icon: Icon }) {
  return <span className={clsx('inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-medium', T[tone], className)}>{Icon && <Icon size={12} />}{children}</span>;
}
