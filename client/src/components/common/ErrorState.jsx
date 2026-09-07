import Button from './Button';
import { FiAlertCircle } from 'react-icons/fi';
export default function ErrorState({ message='Unable to load data. Please try again.', onRetry }) {
  return (
    <div className="flex flex-col items-center justify-center py-12 text-center">
      <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-full bg-danger-50 text-danger-500"><FiAlertCircle size={24} /></div>
      <p className="text-sm text-ink-700">{message}</p>
      {onRetry && <Button variant="secondary" size="sm" className="mt-4" onClick={onRetry}>Try again</Button>}
    </div>
  );
}
