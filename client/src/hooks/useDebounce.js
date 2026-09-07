import { useEffect, useState } from 'react';
export function useDebounce(value, delay = 400) {
  const [d, setD] = useState(value);
  useEffect(() => { const id = setTimeout(() => setD(value), delay); return () => clearTimeout(id); }, [value, delay]);
  return d;
}
