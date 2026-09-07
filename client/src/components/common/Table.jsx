import clsx from '../../utils/clsx';
export default function Table({ columns, rows, loading, empty, rowKey='id' }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-sm">
        <thead className="bg-surface-muted text-left text-xs font-medium uppercase tracking-wide text-ink-500">
          <tr>{columns.map((c) => <th key={c.key} className={clsx('whitespace-nowrap px-4 py-3', c.className)}>{c.label}</th>)}</tr>
        </thead>
        <tbody className="divide-y divide-border">
          {loading ? <tr><td colSpan={columns.length} className="py-12 text-center text-ink-500">Loading…</td></tr>
          : rows.length === 0 ? <tr><td colSpan={columns.length} className="py-12 text-center text-ink-500">{empty || 'No records found'}</td></tr>
          : rows.map((row) => (
            <tr key={row[rowKey]} className="hover:bg-surface-muted/50">
              {columns.map((c) => <td key={c.key} className={clsx('whitespace-nowrap px-4 py-3 text-ink-700', c.cellClassName)}>{c.render ? c.render(row) : row[c.key]}</td>)}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
