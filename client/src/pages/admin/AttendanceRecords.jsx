import { useState } from 'react';
import { FiList } from 'react-icons/fi';
import Card from '../../components/common/Card';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Pagination from '../../components/common/Pagination';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import { attendanceService } from '../../services/attendanceService';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

export default function AttendanceRecords() {
  const [filters, setFilters] = useState({ classId:'', subject:'', status:'', date:'' });
  const [page, setPage] = useState(1);
  const debounced = useDebounce(JSON.stringify(filters), 300);
  const { data: classes } = useApi(() => classService.list(), []);
  const { data, loading, error, refetch } = useApi(() => attendanceService.list({ ...filters, page, limit: 15 }), [debounced, page]);
  const selectedClass = (classes||[]).find((c)=>c._id===filters.classId);
  const columns = [
    { key:'date', label:'Date', render:(r)=>formatDate(r.date) },
    { key:'student', label:'Student', render:(r)=>r.studentId ? `${r.studentId.name} (${r.studentId.studentId})` : '—' },
    { key:'class', label:'Class', render:(r)=>r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key:'subject', label:'Subject' },
    { key:'status', label:'Status', render:(r)=><Badge tone={r.status==='present'?'success':'danger'}>{r.status}</Badge> },
  ];
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div><h2 className="text-2xl font-semibold text-ink-900">Attendance records</h2><p className="text-sm text-ink-500">Browse and filter all attendance entries.</p></div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <Select placeholder="All classes" value={filters.classId} onChange={(e)=>{ setFilters((f)=>({...f, classId:e.target.value, subject:''})); setPage(1); }} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select placeholder="All subjects" value={filters.subject} onChange={(e)=>{ setFilters((f)=>({...f, subject:e.target.value})); setPage(1); }} options={selectedClass?.subjects||[]} disabled={!selectedClass}/>
          <Select placeholder="All status" value={filters.status} onChange={(e)=>{ setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'present',label:'Present'},{value:'absent',label:'Absent'}]}/>
          <div><label className="label">Date</label><input type="date" value={filters.date} onChange={(e)=>{ setFilters((f)=>({...f, date:e.target.value})); setPage(1); }} className="input"/></div>
          <div className="flex items-end"><button onClick={()=>{ setFilters({ classId:'', subject:'', status:'', date:'' }); setPage(1); }} className="btn btn-secondary w-full"><FiList size={14}/> Reset</button></div>
        </div>
        {loading ? <LoadingSpinner/> : (<>
          <Table columns={columns} rows={data?.items||[]} rowKey="_id"/>
          {(!data?.items || data.items.length===0) && <EmptyState title="No attendance records" description="Try changing the filters."/>}
          <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
        </>)}
      </Card>
    </div>
  );
}
