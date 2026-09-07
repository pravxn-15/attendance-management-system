import { forwardRef } from 'react';
import clsx from '../../utils/clsx';
const Select = forwardRef(function Select({ label, error, options=[], className, id, placeholder, ...rest }, ref) {
  const i = id || `s-${Math.random().toString(36).slice(2,9)}`;
  return (
    <div className="w-full">
      {label && <label htmlFor={i} className="label">{label}</label>}
      <select ref={ref} id={i} className={clsx('input', error && 'border-danger-500', className)} {...rest}>
        {placeholder && <option value="">{placeholder}</option>}
        {options.map((o) => typeof o==='string' ? <option key={o} value={o}>{o}</option> : <option key={o.value} value={o.value}>{o.label}</option>)}
      </select>
      {error && <p className="mt-1 text-xs text-danger-500">{error}</p>}
    </div>
  );
});
export default Select;
