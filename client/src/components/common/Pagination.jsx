import { FiChevronLeft, FiChevronRight } from 'react-icons/fi';
import Button from './Button';
export default function Pagination({ page, pages, onChange }) {
  if (!pages || pages <= 1) return null;
  return (
    <div className="flex items-center justify-between border-t border-border px-4 py-3 text-sm">
      <p className="text-ink-500">Page <span className="font-medium text-ink-900">{page}</span> of {pages}</p>
      <div className="flex gap-2">
        <Button variant="secondary" size="sm" disabled={page<=1} onClick={() => onChange(page-1)}><FiChevronLeft size={14}/> Previous</Button>
        <Button variant="secondary" size="sm" disabled={page>=pages} onClick={() => onChange(page+1)}>Next <FiChevronRight size={14}/></Button>
      </div>
    </div>
  );
}
