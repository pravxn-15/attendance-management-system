import clsx from '../../utils/clsx';
const V = { primary:'bg-primary-600 text-white hover:bg-primary-700', secondary:'border border-border bg-surface text-ink-700 hover:bg-surface-muted', danger:'bg-danger-500 text-white hover:bg-danger-600', ghost:'text-ink-700 hover:bg-surface-muted' };
const S = { sm:'px-3 py-1.5 text-sm', md:'px-4 py-2 text-sm', lg:'px-5 py-2.5 text-base' };
export default function Button({ children, variant='primary', size='md', className, loading, disabled, type='button', ...rest }) {
  return (
    <button type={type} disabled={disabled||loading} className={clsx('inline-flex items-center justify-center gap-2 rounded-md font-medium transition', V[variant], S[size], className)} {...rest}>
      {loading && <span className="h-4 w-4 animate-spin rounded-full border-2 border-white/30 border-t-white" />}
      {children}
    </button>
  );
}
