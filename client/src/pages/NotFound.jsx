import { Link } from 'react-router-dom';
import Button from '../components/common/Button';
export default function NotFound() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center bg-surface-muted p-6 text-center">
      <h1 className="text-6xl font-bold text-primary-600">404</h1>
      <p className="mt-3 text-lg text-ink-700">Page not found</p>
      <p className="mt-1 text-sm text-ink-500">The page you're looking for doesn't exist.</p>
      <Link to="/" className="mt-6"><Button>Go home</Button></Link>
    </div>
  );
}
