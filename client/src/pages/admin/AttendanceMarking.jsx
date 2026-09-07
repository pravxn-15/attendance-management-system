import { useEffect, useState } from 'react';
import { format } from 'date-fns';
import { FiCheck, FiX, FiRotateCcw, FiSave } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Select from '../../components/common/Select';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import EmptyState from '../../components/common/EmptyState';
import Badge from '../../components/common/Badge';
import { classService } from '../../services/classService';
import { attendanceService } from '../../services/attendanceService';
import { useApi } from '../../hooks/useApi';
import clsx from '../../utils/clsx';

export default function AttendanceMarking() {
  const { data: classes } = useApi(() => classService.list(), []);
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [date, setDate] = useState(format(new Date(), 'yyyy-MM-dd'));
  const [students, setStudents] = useState([]);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [classInfo, setClassInfo] = useState(null);

  useEffect(() => {
    if (!classId) { setStudents([]); setClassInfo(null); return; }
    (async () => {
      setLoading(true);
      try {
        const data = await attendanceService.getForMarking(classId);
        setClassInfo(data.class);
        const firstSub = data.class.subjects[0] || '';
        setSubject(firstSub);
        const existing = await attendanceService.list({ classId, subject: firstSub, date, limit: 200 });
        const map = new Map((existing.items||[]).map((r)=>[r.studentId._id, r.status]));
        setStudents(data.students.map((s)=>({ ...s, status: map.get(s._id) || 'present' })));
      } catch { /* toast handled */ } finally { setLoading(false); }
    })();
  }, [classId]);

  useEffect(() => {
    if (!classId || !subject) return;
    (async () => {
      try {
        const existing = await attendanceService.list({ classId, subject, date, limit: 200 });
        const map = new Map((existing.items||[]).map((r)=>[r.studentId._id, r.status]));
        setStudents((prev)=>prev.map((s)=>({ ...s, status: map.get(s._id) || 'present' })));
      } catch { /* ignore */ }
    })();
  }, [subject, date, classId]);

  const setStatus = (id, status) => setStudents((p)=>p.map((s)=>s._id===id ? { ...s, status } : s));
  const markAll = (status) => setStudents((p)=>p.map((s)=>({ ...s, status })));
  const reset = () => setStudents((p)=>p.map((s)=>({ ...s, status: 'present' })));
  const save = async () => {
    setSaving(true);
    try {
      await attendanceService.mark({ classId, subject, date, records: students.map((s)=>({ studentId: s._id, status: s.status })) });
      toast.success('Attendance saved successfully');
    } catch { /* toast handled */ } finally { setSaving(false); }
  };

  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Mark attendance</h2><p className="text-sm text-ink-500">Select class, subject and date to begin.</p></div>
      <Card>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <Select label="Class" value={classId} onChange={(e)=>setClassId(e.target.value)} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} disabled={!classInfo} options={classInfo?.subjects||[]}/>
          <div><label className="label">Date</label><input type="date" value={date} onChange={(e)=>setDate(e.target.value)} className="input"/></div>
        </div>
      </Card>
      {classId && (
        <Card title={classInfo ? `${classInfo.name}-${classInfo.section} · ${subject}` : 'Students'} action={
          <div className="flex flex-wrap gap-2">
            <Button size="sm" variant="secondary" onClick={()=>markAll('present')}><FiCheck size={14}/> Mark all present</Button>
            <Button size="sm" variant="secondary" onClick={()=>markAll('absent')}><FiX size={14}/> Mark all absent</Button>
            <Button size="sm" variant="ghost" onClick={reset}><FiRotateCcw size={14}/> Reset</Button>
          </div>
        }>
          {loading ? <LoadingSpinner/> : students.length===0 ? <EmptyState title="No students in this class"/> : (<>
            <div className="hidden sm:block overflow-x-auto">
              <table className="w-full text-sm">
                <thead className="bg-surface-muted text-left text-xs uppercase text-ink-500"><tr><th className="px-4 py-3">Student ID</th><th className="px-4 py-3">Name</th><th className="px-4 py-3 text-right">Status</th></tr></thead>
                <tbody className="divide-y divide-border">
                  {students.map((s)=>(
                    <tr key={s._id}>
                      <td className="px-4 py-3 font-medium text-ink-900">{s.studentId}</td>
                      <td className="px-4 py-3 text-ink-700">{s.name}</td>
                      <td className="px-4 py-3"><div className="flex justify-end gap-2">
                        <StatusButton active={s.status==='present'} tone="success" onClick={()=>setStatus(s._id,'present')}>Present</StatusButton>
                        <StatusButton active={s.status==='absent'}  tone="danger"  onClick={()=>setStatus(s._id,'absent')}>Absent</StatusButton>
                      </div></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <div className="space-y-2 sm:hidden">
              {students.map((s)=>(
                <div key={s._id} className="rounded-md border border-border p-3">
                  <div className="flex items-center justify-between"><div><p className="font-medium text-ink-900">{s.name}</p><p className="text-xs text-ink-500">{s.studentId}</p></div><Badge tone={s.status==='present'?'success':'danger'}>{s.status}</Badge></div>
                  <div className="mt-3 grid grid-cols-2 gap-2">
                    <StatusButton active={s.status==='present'} tone="success" onClick={()=>setStatus(s._id,'present')}>Present</StatusButton>
                    <StatusButton active={s.status==='absent'}  tone="danger"  onClick={()=>setStatus(s._id,'absent')}>Absent</StatusButton>
                  </div>
                </div>
              ))}
            </div>
            <div className="mt-4 flex justify-end"><Button onClick={save} loading={saving}><FiSave size={16}/> Save attendance</Button></div>
          </>)}
        </Card>
      )}
    </div>
  );
}
const StatusButton = ({ active, tone, children, ...rest }) => (
  <button type="button" {...rest} className={clsx('rounded-md px-3 py-1.5 text-sm font-medium transition', active ? (tone==='success' ? 'bg-success-50 text-success-600 ring-1 ring-success-500' : 'bg-danger-50 text-danger-500 ring-1 ring-danger-500') : 'border border-border text-ink-500 hover:bg-surface-muted')}>{children}</button>
);
