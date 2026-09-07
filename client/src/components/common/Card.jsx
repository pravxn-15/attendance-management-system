import clsx from '../../utils/clsx';
export default function Card({ children, className, title, action }) {
  return (
    <div className={clsx('card', className)}>
      {(title || action) && <div className="flex items-center justify-between border-b border-border px-5 py-3">{title && <h3 className="text-sm font-semibold text-ink-900">{title}</h3>}{action}</div>}
      <div className="p-5">{children}</div>
    </div>
  );
}
