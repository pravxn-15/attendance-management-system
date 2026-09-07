import { FiUsers, FiBookOpen, FiCheckCircle, FiXCircle } from 'react-icons/fi';
import { Line, Bar, Doughnut } from 'react-chartjs-2';
import { Chart as ChartJS, CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler } from 'chart.js';
import StatCard from '../../components/common/StatCard';
import Card from '../../components/common/Card';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import { useApi } from '../../hooks/useApi';
import { dashboardService } from '../../services/dashboardService';
import { formatPercent } from '../../utils/attendance';
import { formatDate } from '../../utils/format';
ChartJS.register(CategoryScale, LinearScale, BarElement, LineElement, PointElement, ArcElement, Title, Tooltip, Legend, Filler);

export default function AdminDashboard() {
  const { data, loading, error, refetch } = useApi(() => dashboardService.admin(), []);
  if (loading) return <LoadingSpinner />;
  if (error || !data) return <ErrorState onRetry={refetch} />;
  const weekly = { labels: data.weeklyTrend.map(d=>formatDate(d.date,'MMM dd')), datasets: [
    { label:'Present', data: data.weeklyTrend.map(d=>d.present), borderColor:'#16A34A', backgroundColor:'rgba(22,163,74,0.1)', tension:0.35, fill:true },
    { label:'Absent',  data: data.weeklyTrend.map(d=>d.absent),  borderColor:'#DC2626', backgroundColor:'rgba(220,38,38,0.1)',  tension:0.35, fill:true },
  ]};
  const cls = { labels: data.classStats.map(c=>`${c.className}-${c.section}`), datasets: [{ label:'Present', data: data.classStats.map(c=>c.present), backgroundColor:'#2563EB' }]};
  const sum = { labels:['Present','Absent'], datasets: [{ data:[data.todayPresent,data.todayAbsent], backgroundColor:['#16A34A','#DC2626'], borderWidth:0 }]};
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Dashboard</h2><p className="text-sm text-ink-500">Overview of attendance across all classes.</p></div>
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard label="Total Students" value={data.totalStudents} icon={FiUsers} tone="primary" />
        <StatCard label="Total Classes"  value={data.totalClasses}  icon={FiBookOpen} tone="neutral" />
        <StatCard label="Today's Present" value={data.todayPresent} icon={FiCheckCircle} tone="success" />
        <StatCard label="Today's Absent"  value={data.todayAbsent}  icon={FiXCircle}    tone="danger" />
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <Card title="Weekly attendance trend" className="lg:col-span-2"><div className="h-72"><Line data={weekly} options={{ maintainAspectRatio:false }}/></div></Card>
        <Card title="Today at a glance"><div className="h-72 flex items-center justify-center"><Doughnut data={sum} options={{ maintainAspectRatio:false, plugins:{ legend:{ position:'bottom' } } }}/></div></Card>
      </div>
      <Card title="Class-wise present count (last 7 days)">
        <div className="h-72"><Bar data={cls} options={{ maintainAspectRatio:false }}/></div>
        <div className="mt-4 overflow-x-auto">
          <table className="w-full text-sm">
            <thead className="text-left text-xs uppercase text-ink-500"><tr><th className="px-3 py-2">Class</th><th className="px-3 py-2">Students</th><th className="px-3 py-2">Present</th><th className="px-3 py-2">Attendance</th></tr></thead>
            <tbody className="divide-y divide-border">{data.classStats.map(c => (
              <tr key={c.className}><td className="px-3 py-2 font-medium text-ink-900">{c.className}-{c.section}</td><td className="px-3 py-2 text-ink-700">{c.students}</td><td className="px-3 py-2 text-ink-700">{c.present}</td><td className="px-3 py-2 text-ink-700">{formatPercent(c.percentage)}</td></tr>
            ))}</tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
