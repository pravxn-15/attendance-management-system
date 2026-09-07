import { useEffect, useState } from 'react';
import { FiPlus, FiSearch, FiEdit2, FiTrash2, FiEye } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Input from '../../components/common/Input';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import ErrorState from '../../components/common/ErrorState';
import EmptyState from '../../components/common/EmptyState';
import Pagination from '../../components/common/Pagination';
import Modal from '../../components/common/Modal';
import ConfirmDialog from '../../components/common/ConfirmDialog';
import { studentService } from '../../services/studentService';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';
import { useDebounce } from '../../hooks/useDebounce';
import { formatDate } from '../../utils/format';

const empty = { studentId:'', name:'', email:'', phone:'', department:'', classId:'', semester:1, gender:'Male', dateOfBirth:'', joiningYear:new Date().getFullYear(), status:'active' };

export default function StudentManagement() {
  const [filters, setFilters] = useState({ search:'', classId:'', status:'', department:'' });
  const [page, setPage] = useState(1);
  const debouncedSearch = useDebounce(filters.search);
  const { data, loading, error, refetch } = useApi(() => studentService.list({ ...filters, search: debouncedSearch, page, limit: 10 }), [filters.classId, filters.status, filters.department, debouncedSearch, page]);
  const { data: classes } = useApi(() => classService.list(), []);
  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState(empty);
  const [saving, setSaving] = useState(false);
  const [viewing, setViewing] = useState(null);
  const [deleting, setDeleting] = useState(null);
  const [deletingBusy, setDeletingBusy] = useState(false);

  useEffect(() => { if (editing) setForm({ ...empty, ...editing }); }, [editing]);
  const openCreate = () => { setEditing(null); setForm(empty); setFormOpen(true); };
  const openEdit = (s) => { setEditing(s); setFormOpen(true); };
  const submit = async (e) => {
    e.preventDefault(); setSaving(true);
    try {
      if (editing) { await studentService.update(editing._id, form); toast.success('Student updated successfully'); }
      else { await studentService.create(form); toast.success('Student added successfully'); }
      setFormOpen(false); refetch();
    } catch { /* toast handled */ }
    finally { setSaving(false); }
  };
  const confirmDelete = async () => {
    setDeletingBusy(true);
    try { await studentService.remove(deleting._id); toast.success('Student deleted successfully'); setDeleting(null); refetch(); }
    catch { /* toast handled */ } finally { setDeletingBusy(false); }
  };

  const columns = [
    { key: 'studentId', label: 'Student ID', render: (r) => <span className="font-medium text-ink-900">{r.studentId}</span> },
    { key: 'name', label: 'Name' },
    { key: 'email', label: 'Email' },
    { key: 'department', label: 'Department' },
    { key: 'class', label: 'Class', render: (r) => r.classId ? `${r.classId.name}-${r.classId.section}` : '—' },
    { key: 'semester', label: 'Sem' },
    { key: 'status', label: 'Status', render: (r) => <Badge tone={r.status==='active'?'success':'neutral'}>{r.status}</Badge> },
    { key: 'actions', label: '', cellClassName: 'text-right', render: (r) => (
      <div className="flex justify-end gap-1">
        <button onClick={() => setViewing(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="View"><FiEye size={16}/></button>
        <button onClick={() => openEdit(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="Edit"><FiEdit2 size={16}/></button>
        <button onClick={() => setDeleting(r)} className="rounded p-1.5 text-ink-500 hover:bg-danger-50 hover:text-danger-500" aria-label="Delete"><FiTrash2 size={16}/></button>
      </div>
    )},
  ];

  if (error) return <ErrorState onRetry={refetch} />;
  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div><h2 className="text-2xl font-semibold text-ink-900">Students</h2><p className="text-sm text-ink-500">Manage student records.</p></div>
        <Button onClick={openCreate}><FiPlus size={16}/> Add Student</Button>
      </div>
      <Card>
        <div className="mb-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <div className="relative">
            <FiSearch className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-ink-500" size={16}/>
            <Input placeholder="Search by ID, name, email…" value={filters.search} onChange={(e) => { setFilters((f)=>({...f, search:e.target.value})); setPage(1); }} className="pl-9" />
          </div>
          <Select placeholder="All classes" value={filters.classId} onChange={(e) => { setFilters((f)=>({...f, classId:e.target.value})); setPage(1); }} options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Select placeholder="All statuses" value={filters.status} onChange={(e) => { setFilters((f)=>({...f, status:e.target.value})); setPage(1); }} options={[{value:'active',label:'Active'},{value:'inactive',label:'Inactive'}]}/>
          <Button variant="secondary" onClick={() => setFilters({ search:'', classId:'', status:'', department:'' })}>Reset</Button>
        </div>
        {loading ? <LoadingSpinner/> : (
          <>
            <Table columns={columns} rows={data?.items || []} rowKey="_id"/>
            {(!data?.items || data.items.length===0) && (
              <EmptyState title="No students yet" description="Add your first student to get started." action={<Button onClick={openCreate}><FiPlus size={16}/> Add Student</Button>}/>
            )}
            <Pagination page={data?.page||1} pages={data?.pages||1} onChange={setPage}/>
          </>
        )}
      </Card>
      <Modal open={formOpen} onClose={()=>setFormOpen(false)} title={editing?'Edit student':'Add student'} size="lg">
        <form onSubmit={submit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input label="Student ID" value={form.studentId} onChange={(e)=>setForm({...form, studentId:e.target.value.toUpperCase()})} required/>
          <Input label="Full name"  value={form.name}      onChange={(e)=>setForm({...form, name:e.target.value})} required/>
          <Input label="Email" type="email" value={form.email} onChange={(e)=>setForm({...form, email:e.target.value})} required/>
          <Input label="Phone" value={form.phone} onChange={(e)=>setForm({...form, phone:e.target.value})}/>
          <Input label="Department" value={form.department} onChange={(e)=>setForm({...form, department:e.target.value})} required/>
          <Select label="Class" value={form.classId} onChange={(e)=>setForm({...form, classId:e.target.value})} required options={(classes||[]).map((c)=>({value:c._id,label:`${c.name}-${c.section}`}))}/>
          <Input label="Semester" type="number" min={1} max={12} value={form.semester} onChange={(e)=>setForm({...form, semester:Number(e.target.value)})} required/>
          <Select label="Gender" value={form.gender} onChange={(e)=>setForm({...form, gender:e.target.value})} options={['Male','Female','Other']}/>
          <Input label="Date of birth" type="date" value={form.dateOfBirth ? form.dateOfBirth.slice(0,10) : ''} onChange={(e)=>setForm({...form, dateOfBirth:e.target.value})}/>
          <Input label="Joining year" type="number" min={2000} max={new Date().getFullYear()+1} value={form.joiningYear} onChange={(e)=>setForm({...form, joiningYear:Number(e.target.value)})} required/>
          {editing && <Select label="Status" value={form.status} onChange={(e)=>setForm({...form, status:e.target.value})} options={['active','inactive']} className="sm:col-span-2"/>}
          <div className="sm:col-span-2 mt-2 flex justify-end gap-2">
            <Button variant="secondary" type="button" onClick={()=>setFormOpen(false)}>Cancel</Button>
            <Button type="submit" loading={saving}>{editing?'Save changes':'Add student'}</Button>
          </div>
        </form>
      </Modal>
      <Modal open={!!viewing} onClose={()=>setViewing(null)} title="Student details" size="md">
        {viewing && (
          <dl className="grid grid-cols-1 gap-3 sm:grid-cols-2 text-sm">
            <Detail label="Student ID" value={viewing.studentId}/><Detail label="Name" value={viewing.name}/>
            <Detail label="Email" value={viewing.email}/><Detail label="Phone" value={viewing.phone||'—'}/>
            <Detail label="Department" value={viewing.department}/><Detail label="Class" value={viewing.classId ? `${viewing.classId.name}-${viewing.classId.section}` : '—'}/>
            <Detail label="Semester" value={viewing.semester}/><Detail label="Gender" value={viewing.gender}/>
            <Detail label="Date of birth" value={formatDate(viewing.dateOfBirth)}/><Detail label="Joining year" value={viewing.joiningYear}/>
            <Detail label="Status" value={<Badge tone={viewing.status==='active'?'success':'neutral'}>{viewing.status}</Badge>}/>
          </dl>
        )}
      </Modal>
      <ConfirmDialog open={!!deleting} onClose={()=>setDeleting(null)} onConfirm={confirmDelete} title="Delete student" message={`Are you sure you want to delete ${deleting?.name}? This cannot be undone.`} confirmText="Delete" loading={deletingBusy}/>
    </div>
  );
}
const Detail = ({ label, value }) => (<div><dt className="text-xs font-medium uppercase tracking-wide text-ink-500">{label}</dt><dd className="mt-1 text-ink-900">{value}</dd></div>);
