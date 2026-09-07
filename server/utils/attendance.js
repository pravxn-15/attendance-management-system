exports.calculatePercentage = (present, total) => {
  if (!total || total === 0) return null;
  return Number(((present / total) * 100).toFixed(2));
};
exports.getAttendanceStatus = (p) => {
  if (p === null) return { label: 'N/A', tone: 'neutral' };
  if (p >= 90) return { label: 'Excellent', tone: 'success' };
  if (p >= 75) return { label: 'Good', tone: 'primary' };
  if (p >= 65) return { label: 'Warning', tone: 'warning' };
  return { label: 'Critical', tone: 'danger' };
};
exports.buildSubjectStats = function (records) {
  const map = new Map();
  for (const r of records) {
    if (!map.has(r.subject)) map.set(r.subject, { subject: r.subject, total: 0, present: 0, absent: 0 });
    const e = map.get(r.subject);
    e.total += 1;
    if (r.status === 'present') e.present += 1; else e.absent += 1;
  }
  return Array.from(map.values()).map((s) => ({ ...s, percentage: this.calculatePercentage(s.present, s.total) }));
};
