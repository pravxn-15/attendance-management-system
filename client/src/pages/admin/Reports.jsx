import { useState } from 'react';
import { Bar, Line } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import { format } from 'date-fns';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Select from '../../components/common/Select';
import StatCard from '../../components/common/StatCard';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { FiCalendar, FiUsers, FiCheckCircle, FiXCircle } from 'react-icons/fi';
import { reportService } from '../../services/reportService';
import { classService } from '../../services/classService';
import { studentService } from '../../services/studentService';
import { useApi } from '../../hooks/useApi';
import { formatPercent } from '../../utils/attendance';
import clsx from '../../utils/clsx';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, Title, Tooltip, Legend, Filler);

const tabs = [{id:'daily',label:'Daily report'},{id:'monthly',label:'Monthly report'},{id:'student',label:'Student report'}];

export default function Reports() {
  const [tab, setTab] = useState('daily');
  const { data: classes } = useApi(() => classService.list(), []);
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Reports</h2><p className="text-sm text-ink-500">Generate daily, monthly and student-wise attendance reports.</p></div>
      <div className="flex gap-1 rounded-md border border-border bg-surface p-1 w-fit">
        {tabs.map((t)=>(<button key={t.id} onClick={()=>setTab(t.id)} className={clsx('rounded px-3 py-1.5 text-sm font-medium transition', tab===t.id ? 'bg-primary-600 text-white' : 'text-ink-700 hover:bg-surface-muted')}>{t.label}</button>))}
      </div>
      {tab==='daily' && <DailyReport classes={classes||[]}/>}
      {tab==='monthly' && <MonthlyReport classes={classes||[]}/>}
      {tab==='student' && <StudentReport classes={classes||[]}/>}
    </div>
  );
}

const useReport = (fetcher, deps) => {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [reload, setReload] = useState(0);
  const run = async () => { setLoading(true); setError(null); try { setData(await fetcher()); } catch (e) { setError(e.response?.data?.message || 'Failed to load'); } finally { setLoading(false); } };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  useEffect(() => { run(); }, [...deps, reload]);
  return { data, loading, error, refetch: () => setReload(n=>n+1) };
};
import { useEffect } from 'react';

function DailyReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [date, setDate] = useState(format(new Date(), 'yyyy-MM-dd'));
  const selectedClass = classes.find((c)=>c._id===classId);
  const { data, loading, error, refetch } = useReport(() => reportService.daily({ classId, subject, date }), [classId, subject, date]);
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setSubject(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <div><label className="label">Date</label><input type="date" value={date} onChange={(e)=>setDate(e.target.value)} className="input"/></div>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (<>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Total students" value={data.total} icon={FiUsers} tone="primary"/>
          <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
          <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
          <StatCard label="Percentage" value={formatPercent(data.percentage)} icon={FiCalendar} tone="neutral"/>
        </div>
        <Card title="Student list">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="bg-surface-muted text-left text-xs uppercase text-ink-500"><tr><th className="px-4 py-3">ID</th><th className="px-4 py-3">Name</th><th className="px-4 py-3">Status</th></tr></thead>
              <tbody className="divide-y divide-border">{data.details.map((d)=>(<tr key={d.studentId}><td className="px-4 py-3 font-medium text-ink-900">{d.studentId}</td><td className="px-4 py-3">{d.name}</td><td className="px-4 py-3"><span className={clsx('inline-flex rounded-full px-2.5 py-0.5 text-xs font-medium', d.status==='present'?'bg-success-50 text-success-600':d.status==='absent'?'bg-danger-50 text-danger-500':'bg-surface-muted text-ink-500')}>{d.status}</span></td></tr>))}</tbody>
            </table>
          </div>
        </Card>
      </>)}
    </div>
  );
}

function MonthlyReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [subject, setSubject] = useState('');
  const [month, setMonth] = useState(new Date().getMonth()+1);
  const [year, setYear] = useState(new Date().getFullYear());
  const selectedClass = classes.find((c)=>c._id===classId);
  const { data, loading, error, refetch } = useReport(() => reportService.monthly({ classId, subject, month, year }), [classId, subject, month, year]);
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-4">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setSubject(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Subject" value={subject} onChange={(e)=>setSubject(e.target.value)} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <Select label="Month" value={month} onChange={(e)=>setMonth(Number(e.target.value))} options={Array.from({length:12},(_,i)=>({value:i+1,label:format(new Date(2000,i,1),'MMMM')}))}/>
          <Select label="Year" value={year} onChange={(e)=>setYear(Number(e.target.value))} options={[year-1,year,year+1]}/>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-5">
          <StatCard label="Working days" value={data.workingDays} icon={FiCalendar} tone="neutral"/>
          <StatCard label="Total records" value={data.total} icon={FiUsers} tone="primary"/>
          <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
          <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
          <StatCard label="Percentage" value={formatPercent(data.percentage)} tone="primary"/>
        </div>
      )}
    </div>
  );
}

function StudentReport({ classes }) {
  const [classId, setClassId] = useState('');
  const [studentId, setStudentId] = useState('');
  const { data: students } = useApi(() => classId ? studentService.list({ classId, limit: 100 }) : Promise.resolve({ items: [] }), [classId]);
  const { data, loading, error, refetch } = useReport(() => reportService.student(studentId), [studentId]);
  const subjectChart = data && { labels: data.subjectStats.map(s=>s.subject), datasets: [
    { label:'Present', data: data.subjectStats.map(s=>s.present), backgroundColor:'#16A34A' },
    { label:'Absent', data: data.subjectStats.map(s=>s.absent), backgroundColor:'#DC2626' },
  ]};
  const trendChart = data && { labels: data.monthly.map(m=>m.month), datasets: [
    { label:'Present', data: data.monthly.map(m=>m.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent', data: data.monthly.map(m=>m.absent), borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)', tension:0.35, fill:true },
  ]};
  return (
    <div className="space-y-4">
      <Card>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <Select label="Class" value={classId} onChange={(e)=>{ setClassId(e.target.value); setStudentId(''); }} options={classes.map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select label="Student" value={studentId} onChange={(e)=>setStudentId(e.target.value)} disabled={!classId} options={(students?.items||[]).map((s)=>({value:s._id,label:`${s.name} (${s.studentId})`}))}/>
        </div>
        <div className="mt-3 flex justify-end"><Button onClick={refetch} disabled={!studentId}>Generate</Button></div>
      </Card>
      {loading && <LoadingSpinner/>}
      {error && <ErrorState message={error} onRetry={refetch}/>}
      {data && !loading && (<>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <StatCard label="Overall" value={formatPercent(data.overall)} tone="primary"/>
          <StatCard label="Total" value={data.total} tone="neutral"/>
          <StatCard label="Present" value={data.present} tone="success"/>
          <StatCard label="Absent" value={data.absent} tone="danger"/>
        </div>
        {data.subjectStats.length>0 && (
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Card title="Subject-wise attendance"><div className="h-72"><Bar data={subjectChart} options={{ maintainAspectRatio:false }}/></div></Card>
            <Card title="Monthly trend"><div className="h-72"><Line data={trendChart} options={{ maintainAspectRatio:false }}/></div></Card>
          </div>
        )}
        {data.subjectStats.length===0 && <EmptyState title="No attendance data yet"/>}
      </>)}
    </div>
  );
}
