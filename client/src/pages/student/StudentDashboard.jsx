import { FiCheckCircle, FiXCircle, FiCalendar, FiPercent } from 'react-icons/fi';
import { Bar, Doughnut, Line } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import StatCard from '../../components/common/StatCard';
import Card from '../../components/common/Card';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { useApi } from '../../hooks/useApi';
import { dashboardService } from '../../services/dashboardService';
import { authService } from '../../services/authService';
import { formatPercent, getAttendanceTone } from '../../utils/attendance';
import { formatDate, greeting } from '../../utils/format';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler);

export default function StudentDashboard() {
  const { data, loading, error, refetch } = useApi(() => dashboardService.student(), []);
  const { data: me } = useApi(() => authService.me(), []);
  if (loading || !me) return <LoadingSpinner/>;
  if (error || !data) return <ErrorState onRetry={refetch}/>;
  const tone = getAttendanceTone(data.overall);
  const fullName = me.email.split('@')[0].replace(/[._]/g,' ').replace(/\b\w/g,(c)=>c.toUpperCase());
  const monthlyChart = { labels: data.monthly.map(m=>m.month), datasets: [
    { label:'Present', data: data.monthly.map(m=>m.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent',  data: data.monthly.map(m=>m.absent),  borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)',  tension:0.35, fill:true },
  ]};
  const summaryChart = { labels:['Present','Absent'], datasets:[{ data:[data.present,data.absent], backgroundColor:['#16A34A','#DC2626'], borderWidth:0 }]};
  const subjectChart = { labels: data.subjectStats.map(s=>s.subject), datasets:[{ label:'Attendance %', data: data.subjectStats.map(s=>s.percentage||0), backgroundColor:'#2563EB' }]};
  const subjectColumns = [
    { key:'subject', label:'Subject' },
    { key:'total', label:'Total', render:(r)=>r.total },
    { key:'present', label:'Present', render:(r)=><span className="text-success-600">{r.present}</span> },
    { key:'absent', label:'Absent', render:(r)=><span className="text-danger-500">{r.absent}</span> },
    { key:'percentage', label:'Percentage', render:(r)=>{ const t=getAttendanceTone(r.percentage); return <Badge tone={t.tone}>{formatPercent(r.percentage)} · {t.label}</Badge>; } },
  ];
  const recentColumns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'subject', label:'Subject' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">{greeting()}, {fullName}</h2><p className="text-sm text-ink-500">Here's a snapshot of your attendance.</p></div>
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="Overall attendance" value={formatPercent(data.overall)} icon={FiPercent} tone={tone.tone==='neutral'?'primary':tone.tone} hint={tone.label}/>
        <StatCard label="Total classes" value={data.total} icon={FiCalendar} tone="neutral"/>
        <StatCard label="Present" value={data.present} icon={FiCheckCircle} tone="success"/>
        <StatCard label="Absent" value={data.absent} icon={FiXCircle} tone="danger"/>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <Card title="Monthly trend" className="lg:col-span-2"><div className="h-72"><Line data={monthlyChart} options={{ maintainAspectRatio:false }}/></div></Card>
        <Card title="Overall ratio"><div className="h-72 flex items-center justify-center"><Doughnut data={summaryChart} options={{ maintainAspectRatio:false, plugins:{ legend:{ position:'bottom' } } }}/></div></Card>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <Card title="Subject-wise attendance">
          {data.subjectStats.length>0 ? (<>
            <Table columns={subjectColumns} rows={data.subjectStats} rowKey="subject"/>
            <div className="mt-4 h-56"><Bar data={subjectChart} options={{ maintainAspectRatio:false, scales:{ y:{ max:100 } } }}/></div>
          </>) : <EmptyState title="No subject data yet"/>}
        </Card>
        <Card title="Recent attendance">
          {data.recent.length>0 ? <Table columns={recentColumns} rows={data.recent} rowKey="_id"/> : <EmptyState title="No recent records"/>}
        </Card>
      </div>
    </div>
  );
}
