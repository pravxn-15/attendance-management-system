import { useState } from 'react';
import { FiPlus, FiEdit2, FiTrash2 } from 'react-icons/fi';
import toast from 'react-hot-toast';
import Card from '../../components/common/Card';
import Button from '../../components/common/Button';
import Input from '../../components/common/Input';
import Select from '../../components/common/Select';
import Table from '../../components/common/Table';
import Badge from '../../components/common/Badge';
import Modal from '../../components/common/Modal';
import ConfirmDialog from '../../components/common/ConfirmDialog';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import EmptyState from '../../components/common/EmptyState';
import ErrorState from '../../components/common/ErrorState';
import { classService } from '../../services/classService';
import { useApi } from '../../hooks/useApi';

const empty = { name:'', department:'', year:'I', semester:1, section:'A', academicYear:'2025-2026', subjects:'', status:'active' };

export default function ClassManagement() {
  const { data: classes, loading, error, refetch } = useApi(() => classService.list(), []);
  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState(null);
  const [form, setForm] = useState(empty);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(null);
  const [deletingBusy, setDeletingBusy] = useState(false);

  const open = (cls) => { if (cls) { setEditing(cls); setForm({ ...empty, ...cls, subjects: (cls.subjects||[]).join(', ') }); } else { setEditing(null); setForm(empty); } setFormOpen(true); };
  const submit = async (e) => {
    e.preventDefault(); setSaving(true);
    try {
      const payload = { ...form, subjects: form.subjects.split(',').map(s=>s.trim()).filter(Boolean) };
      if (editing) { await classService.update(editing._id, payload); toast.success('Class updated'); }
      else { await classService.create(payload); toast.success('Class created'); }
      setFormOpen(false); refetch();
    } catch { /* toast handled */ } finally { setSaving(false); }
  };
  const confirmDelete = async () => { setDeletingBusy(true); try { await classService.remove(deleting._id); toast.success('Class deleted'); setDeleting(null); refetch(); } catch { /* toast handled */ } finally { setDeletingBusy(false); } };

  const columns = [
    { key:'name', label:'Class' }, { key:'department', label:'Department' }, { key:'year', label:'Year' }, { key:'semester', label:'Sem' },
    { key:'section', label:'Section' }, { key:'academicYear', label:'Academic Year' },
    { key:'subjects', label:'Subjects', render: (r) => r.subjects?.length || 0 },
    { key:'status', label:'Status', render: (r) => <Badge tone={r.status==='active'?'success':'neutral'}>{r.status}</Badge> },
    { key:'actions', label:'', cellClassName:'text-right', render: (r) => (
      <div className="flex justify-end gap-1">
        <button onClick={()=>open(r)} className="rounded p-1.5 text-ink-500 hover:bg-surface-muted hover:text-ink-900" aria-label="Edit"><FiEdit2 size={16}/></button>
        <button onClick={()=>setDeleting(r)} className="rounded p-1.5 text-ink-500 hover:bg-danger-50 hover:text-danger-500" aria-label="Delete"><FiTrash2 size={16}/></button>
      </div>
    )},
  ];
  if (error) return <ErrorState onRetry={refetch}/>;
  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between"><div><h2 className="text-2xl font-semibold text-ink-900">Classes</h2><p className="text-sm text-ink-500">Manage class groups and subjects.</p></div><Button onClick={()=>open(null)}><FiPlus size={16}/> New class</Button></div>
      <Card>{loading ? <LoadingSpinner/> : (<>
        <Table columns={columns} rows={classes||[]} rowKey="_id"/>
        {(!classes || classes.length===0) && <EmptyState title="No classes yet" description="Create your first class." action={<Button onClick={()=>open(null)}>New class</Button>}/>}
      </>)}</Card>
      <Modal open={formOpen} onClose={()=>setFormOpen(false)} title={editing?'Edit class':'New class'} size="lg">
        <form onSubmit={submit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input label="Class name" value={form.name} onChange={(e)=>setForm({...form, name:e.target.value})} required placeholder="CSE - A"/>
          <Input label="Department" value={form.department} onChange={(e)=>setForm({...form, department:e.target.value})} required/>
          <Select label="Year" value={form.year} onChange={(e)=>setForm({...form, year:e.target.value})} options={['I','II','III','IV']}/>
          <Input label="Semester" type="number" min={1} max={12} value={form.semester} onChange={(e)=>setForm({...form, semester:Number(e.target.value)})} required/>
          <Input label="Section" value={form.section} onChange={(e)=>setForm({...form, section:e.target.value.toUpperCase()})} required/>
          <Input label="Academic year" value={form.academicYear} onChange={(e)=>setForm({...form, academicYear:e.target.value})} required placeholder="2025-2026"/>
          <Input label="Subjects (comma separated)" value={form.subjects} onChange={(e)=>setForm({...form, subjects:e.target.value})} className="sm:col-span-2"/>
          {editing && <Select label="Status" value={form.status} onChange={(e)=>setForm({...form, status:e.target.value})} options={['active','inactive']} className="sm:col-span-2"/>}
          <div className="sm:col-span-2 mt-2 flex justify-end gap-2"><Button variant="secondary" type="button" onClick={()=>setFormOpen(false)}>Cancel</Button><Button type="submit" loading={saving}>{editing?'Save':'Create'}</Button></div>
        </form>
      </Modal>
      <ConfirmDialog open={!!deleting} onClose={()=>setDeleting(null)} onConfirm={confirmDelete} title="Delete class" message={`Delete "${deleting?.name}"?`} confirmText="Delete" loading={deletingBusy}/>
    </div>
  );
}
