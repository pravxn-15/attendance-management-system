import { format, formatDistanceToNow, parseISO } from 'date-fns';
export const formatDate = (d, f='MMM dd, yyyy') => d ? format(typeof d==='string' ? parseISO(d) : d, f) : '—';
export const formatDateTime = (d) => d ? format(typeof d==='string' ? parseISO(d) : d, 'MMM dd, yyyy · h:mm a') : '—';
export const timeAgo = (d) => d ? formatDistanceToNow(typeof d==='string' ? parseISO(d) : d, { addSuffix: true }) : '—';
export const greeting = () => { const h = new Date().getHours(); return h<12 ? 'Good morning' : h<17 ? 'Good afternoon' : 'Good evening'; };
