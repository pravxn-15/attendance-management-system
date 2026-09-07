import { forwardRef } from 'react';
import clsx from '../../utils/clsx';
const Input = forwardRef(function Input({ label, error, hint, className, id, ...rest }, ref) {
  const i = id || `i-${Math.random().toString(36).slice(2,9)}`;
  return (
    <div className="w-full">
      {label && <label htmlFor={i} className="label">{label}</label>}
      <input ref={ref} id={i} className={clsx('input', error && 'border-danger-500', className)} aria-invalid={!!error} {...rest} />
      {error ? <p className="mt-1 text-xs text-danger-500">{error}</p> : hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
    </div>
  );
});
export default Input;
