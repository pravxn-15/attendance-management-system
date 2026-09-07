import { useEffect } from 'react';
import Sidebar from './Sidebar';
export default function MobileDrawer({ open, onClose }) {
  useEffect(() => { const k = (e) => e.key==='Escape' && onClose(); if (open) window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k); }, [open, onClose]);
  return (
    <div className={`fixed inset-0 z-40 lg:hidden ${open ? '' : 'pointer-events-none'}`} aria-hidden={!open}>
      <div className={`absolute inset-0 bg-ink-900/50 transition-opacity ${open ? 'opacity-100' : 'opacity-0'}`} onClick={onClose} />
      <aside className={`absolute inset-y-0 left-0 w-72 max-w-[85vw] bg-surface shadow-xl transition-transform ${open ? 'translate-x-0' : '-translate-x-full'}`}>
        <Sidebar onNavigate={onClose} />
      </aside>
    </div>
  );
}
