import clsx from '../../utils/clsx';
export default function LoadingSpinner({ className, label }) {
  return <div className={clsx('flex items-center justify-center gap-2 py-10 text-ink-500', className)} role="status"><span className="h-5 w-5 animate-spin rounded-full border-2 border-ink-300 border-t-primary-600" />{label && <span className="text-sm">{label}</span>}</div>;
}
