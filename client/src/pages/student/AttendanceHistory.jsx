import { useState } from 'react';
import Card from '../../components/common/Card';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Select from '../../components/common/Select';
import Input from '../../components/common/Input';
import Pagination from '../../components/common/Pagination';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { attendanceService } from '../../services/attendanceService';
import { authService } from '../../services/authService';
import { studentService } from '../../services/studentService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

export default function AttendanceHistory() {
  const [page, setPage] = useState(1);
  const [filters, setFilters] = useState({ month:'', year:'', status:'', subject:'' });
  const { data: me } = useApi(() => authService.me(), []);
  const { data: studentProfile } = useApi(() => me ? studentService.list({ email: me.email, limit: 1 }) : Promise.resolve({ items: [] }), [me?.email]);
  const studentId = studentProfile?.items?.[0]?._id;
  const debounced = useDebounce(JSON.stringify(filters), 300);
  const { data, loading, error, refetch } = useApi(() => studentId ? attendanceService.list({ studentId, ...filters, page, limit: 15 }) : Promise.resolve({ items: [], total: 0, page: 1, pages: 1 }), [studentId, debounced, page]);
  const columns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'subject', label:'Subject' },
    { key:'class', label:'Class', render:(r)=>r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  const yearOpts = (() => { const y = new Date().getFullYear(); return [y-1, y, y+1]; })();
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Attendance history</h2><p className="text-sm text-ink-500">Browse and filter your past attendance.</p></div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <Select placeholder="All months" value={filters.month} onChange={(e)=>{ setFilters((f)=>({...f, month:e.target.value})); setPage(1); }} options={Array.from({length:12},(_,i)=>({value:i+1,label:new Date(2000,i,1).toLocaleString('default',{month:'long'})}))}/>
          <Select placeholder="All years" value={filters.year} onChange={(e)=>{ setFilters((f)=>({...f, year:e.target.value})); setPage(1); }} options={yearOpts}/>
          <Input placeholder="Subject" value={filters.subject} onChange={(e)=>{ setFilters((f)=>({...f, subject:e.target.value})); setPage(1); }}/>
          <Select placeholder="All status" value={filters.status} onChange={(e)=>{ setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'present',label:'Present'},{value:'absent',label:'Absent'}]}/>
          <button onClick={()=>{ setFilters({ month:'', year:'', status:'', subject:'' }); setPage(1); }} className="btn btn-secondary">Reset</button>
        </div>
        {loading ? <LoadingSpinner/> : (<>
          <Table columns={columns} rows={data?.items||[]} rowKey="_id"/>
          {(!data?.items || data.items.length===0) && <EmptyState title="No records found" description="Try changing the filters."/>}
          <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
        </>)}
      </Card>
    </div>
  );
}
