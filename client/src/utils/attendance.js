export const formatPercent = (p) => (p === null || p === undefined ? 'N/A' : `${p}%`);
export const getAttendanceTone = (p) => {
  if (p === null || p === undefined) return { label: 'N/A', tone: 'neutral' };
  if (p >= 90) return { label: 'Excellent', tone: 'success' };
  if (p >= 75) return { label: 'Good', tone: 'primary' };
  if (p >= 65) return { label: 'Warning', tone: 'warning' };
  return { label: 'Critical', tone: 'danger' };
};
