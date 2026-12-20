import React, { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AlertCircle, CheckCircle2, ClipboardCheck, Plus, RotateCcw, Trash2 } from 'lucide-react';
import EmptyState from '../../components/common/EmptyState';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import evidenceService from '../../services/evidenceService';
import parcelService from '../../services/parcelService';
import returnService from '../../services/returnService';

const checks = [
  ['outerBoxIntact', 'Outer box intact'],
  ['securitySealIntact', 'Security seal intact'],
  ['accessoriesPresent', 'Original accessories present'],
  ['itemMatchesOriginal', 'Item matches dispatch'],
];
const statuses = ['Pending Inspection', 'Valid Return', 'Dispute Required'];
const messageFrom = (error) => error.response?.data?.message || error.message || 'The request could not be completed.';

export default function ReturnsPage() {
  const navigate = useNavigate();
  const [returns, setReturns] = useState([]);
  const [parcels, setParcels] = useState([]);
  const [evidence, setEvidence] = useState([]);
  const [selected, setSelected] = useState(null);
  const [evidenceIds, setEvidenceIds] = useState([]);
  const [filter, setFilter] = useState('All');
  const [form, setForm] = useState({ parcelId: '', reason: '', returnDate: new Date().toISOString().slice(0, 10) });
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  const visibleReturns = useMemo(
    () => filter === 'All' ? returns : returns.filter((item) => item.status === filter),
    [filter, returns]
  );

  const load = async () => {
    setLoading(true);
    setError('');
    try {
      const [returnData, parcelData] = await Promise.all([
        returnService.getReturns(),
        parcelService.getParcels({ limit: 100, sortBy: 'createdAt', order: 'desc' }),
      ]);
      setReturns(returnData.returns || []);
      setParcels(parcelData.parcels || []);
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { load(); }, []);

  const selectAudit = async (audit) => {
    setSelected(audit);
    setEvidenceIds((audit.evidenceIds || []).map((item) => String(item._id || item)));
    try {
      const result = await evidenceService.getParcelEvidence(audit.parcelId?._id || audit.parcelId);
      setEvidence(result.evidence || []);
      setError('');
    } catch (requestError) {
      setError(messageFrom(requestError));
    }
  };

  const createAudit = async (event) => {
    event.preventDefault();
    setSaving(true);
    setError('');
    setNotice('');
    try {
      const result = await returnService.createReturn(form);
      await load();
      const created = await returnService.getReturn(result.audit._id);
      await selectAudit(created.audit);
      setForm({ parcelId: '', reason: '', returnDate: new Date().toISOString().slice(0, 10) });
      setNotice('Return audit created.');
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setSaving(false);
    }
  };

  const saveAudit = async (event) => {
    event.preventDefault();
    if (!selected) return;
    setSaving(true);
    setError('');
    setNotice('');
    try {
      const result = await returnService.updateReturn(selected._id, {
        reason: selected.reason,
        returnDate: selected.returnDate,
        condition: selected.condition,
        status: selected.status,
        evidenceIds,
      });
      await load();
      const updated = await returnService.getReturn(result.audit._id);
      await selectAudit(updated.audit);
      setNotice('Return inspection saved.');
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setSaving(false);
    }
  };

  const deleteAudit = async () => {
    if (!selected || !window.confirm(`Delete return audit ${selected.auditCode}?`)) return;
    setSaving(true);
    setError('');
    try {
      await returnService.deleteReturn(selected._id);
      setSelected(null);
      await load();
      setNotice('Return audit deleted.');
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setSaving(false);
    }
  };

  if (loading) return <LoadingSpinner fullPage text="Loading return audits..." />;

  return (
    <div className="mx-auto max-w-7xl space-y-6">
      <header className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
        <div>
          <div className="flex items-center gap-2"><RotateCcw className="text-brand-red" size={21} /><h1 className="font-heading text-2xl font-bold text-brand-text">Return inspection</h1></div>
          <p className="mt-1 text-sm text-brand-muted">Compare returned parcels with dispatch evidence and record inspection findings.</p>
        </div>
        <span className="rounded-full border border-brand-border bg-white px-3 py-1.5 text-xs font-semibold text-brand-text">{returns.length} audits</span>
      </header>

      {error && <div role="alert" className="flex items-start gap-2 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-700"><AlertCircle size={17} />{error}</div>}
      {notice && <div role="status" className="flex items-center gap-2 rounded-lg border border-emerald-200 bg-emerald-50 p-3 text-sm text-emerald-700"><CheckCircle2 size={17} />{notice}</div>}

      <div className="grid gap-6 lg:grid-cols-[minmax(280px,0.8fr)_minmax(0,1.6fr)]">
        <section className="space-y-4">
          <form onSubmit={createAudit} className="space-y-3 rounded-xl border border-brand-border bg-white p-5 shadow-card">
            <h2 className="flex items-center gap-2 font-heading text-sm font-bold text-brand-text"><Plus size={17} className="text-brand-red" />Start a return audit</h2>
            <label className="block text-xs font-semibold text-brand-muted">Parcel
              <select required value={form.parcelId} onChange={(event) => setForm({ ...form, parcelId: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border bg-white px-3 text-sm text-brand-text">
                <option value="">Select a parcel</option>
                {parcels.map((parcel) => <option key={parcel._id} value={parcel._id}>{parcel.parcelCode} · {parcel.orderId}</option>)}
              </select>
            </label>
            <label className="block text-xs font-semibold text-brand-muted">Return date
              <input required type="date" value={form.returnDate} onChange={(event) => setForm({ ...form, returnDate: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border px-3 text-sm text-brand-text" />
            </label>
            <label className="block text-xs font-semibold text-brand-muted">Return reason
              <textarea required maxLength={1000} value={form.reason} onChange={(event) => setForm({ ...form, reason: event.target.value })} placeholder="Describe the reported issue..." rows={3} className="mt-1 w-full rounded-lg border border-brand-border px-3 py-2 text-sm text-brand-text" />
            </label>
            <button disabled={saving || !parcels.length} className="flex h-10 w-full items-center justify-center gap-2 rounded-lg bg-brand-red text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-50"><Plus size={16} />{saving ? 'Saving...' : 'Create audit'}</button>
            {!parcels.length && <p className="text-xs text-brand-muted">Register a parcel before starting its return audit.</p>}
          </form>

          <div className="overflow-hidden rounded-xl border border-brand-border bg-white shadow-card">
            <div className="flex items-center justify-between border-b border-brand-border p-4">
              <h2 className="text-xs font-bold uppercase tracking-wider text-brand-text">Return queue</h2>
              <select aria-label="Filter return audits" value={filter} onChange={(event) => setFilter(event.target.value)} className="rounded-md border border-brand-border px-2 py-1 text-xs">
                {['All', ...statuses].map((status) => <option key={status}>{status}</option>)}
              </select>
            </div>
            {visibleReturns.length ? <div className="divide-y divide-brand-border">
              {visibleReturns.map((audit) => (
                <button key={audit._id} onClick={() => selectAudit(audit)} className={`w-full p-4 text-left hover:bg-gray-50 ${selected?._id === audit._id ? 'bg-red-50/60 ring-1 ring-inset ring-brand-red/20' : ''}`}>
                  <span className="flex items-center justify-between gap-2"><span className="font-mono text-xs font-bold text-brand-text">{audit.auditCode}</span><span className="text-[10px] font-semibold text-brand-muted">{audit.status}</span></span>
                  <span className="mt-1 block text-xs text-brand-muted">{audit.parcelId?.parcelCode || 'Parcel'} · {new Date(audit.returnDate).toLocaleDateString()}</span>
                  <span className="mt-1 block truncate text-xs text-brand-text">{audit.reason}</span>
                </button>
              ))}
            </div> : <EmptyState title="No return audits" description="Create an audit when a customer return arrives." />}
          </div>
        </section>

        <section className="rounded-xl border border-brand-border bg-white p-5 shadow-card sm:p-6">
          {selected ? <form onSubmit={saveAudit} className="space-y-5">
            <div className="flex flex-wrap items-start justify-between gap-3 border-b border-brand-border pb-4">
              <div><p className="font-mono text-xs font-bold uppercase text-brand-red">{selected.auditCode}</p><h2 className="mt-1 font-heading text-lg font-bold text-brand-text">{selected.parcelId?.parcelCode || 'Return inspection'}</h2><p className="text-xs text-brand-muted">{selected.parcelId?.courierCompany} · Tracking {selected.parcelId?.trackingNumber}</p></div>
              <button type="button" onClick={deleteAudit} disabled={saving} aria-label="Delete return audit" className="rounded-lg border border-red-200 p-2 text-red-600 hover:bg-red-50"><Trash2 size={16} /></button>
            </div>
            <label className="block text-xs font-semibold text-brand-muted">Reported reason
              <textarea required value={selected.reason} onChange={(event) => setSelected({ ...selected, reason: event.target.value })} rows={2} className="mt-1 w-full rounded-lg border border-brand-border px-3 py-2 text-sm text-brand-text" />
            </label>
            <div>
              <h3 className="mb-2 text-xs font-bold uppercase tracking-wider text-brand-text">Condition checklist</h3>
              <div className="grid gap-2 sm:grid-cols-2">{checks.map(([key, label]) => <label key={key} className="flex items-center gap-2 rounded-lg border border-brand-border p-3 text-sm text-brand-text"><input type="checkbox" checked={Boolean(selected.condition?.[key])} onChange={(event) => setSelected({ ...selected, condition: { ...selected.condition, [key]: event.target.checked } })} className="accent-red-600" />{label}</label>)}</div>
            </div>
            <label className="block text-xs font-semibold text-brand-muted">Inspection notes
              <textarea maxLength={2000} value={selected.condition?.notes || ''} onChange={(event) => setSelected({ ...selected, condition: { ...selected.condition, notes: event.target.value } })} rows={3} className="mt-1 w-full rounded-lg border border-brand-border px-3 py-2 text-sm text-brand-text" />
            </label>
            <div>
              <h3 className="mb-2 text-xs font-bold uppercase tracking-wider text-brand-text">Attach parcel evidence</h3>
              {evidence.length ? <div className="max-h-44 space-y-2 overflow-auto">{evidence.map((item) => <label key={item._id} className="flex items-center gap-2 rounded-lg border border-brand-border p-2 text-xs text-brand-text"><input type="checkbox" checked={evidenceIds.includes(String(item._id))} onChange={(event) => setEvidenceIds(event.target.checked ? [...evidenceIds, String(item._id)] : evidenceIds.filter((id) => id !== String(item._id)))} className="accent-red-600" /><span className="min-w-0 flex-1 truncate">{item.originalFilename}</span><span className="font-mono text-[10px] text-brand-muted">{item.evidenceType}</span></label>)}</div> : <p className="text-xs text-brand-muted">No evidence is attached to this parcel yet.</p>}
            </div>
            <div className="flex flex-wrap items-center justify-between gap-3 border-t border-brand-border pt-4">
              <label className="text-xs font-semibold text-brand-muted">Audit outcome
                <select value={selected.status} onChange={(event) => setSelected({ ...selected, status: event.target.value })} className="ml-2 rounded-lg border border-brand-border px-2 py-2 text-xs text-brand-text">{statuses.map((status) => <option key={status}>{status}</option>)}</select>
              </label>
              <div className="flex flex-wrap gap-2">
                <button type="button" onClick={() => navigate(`/disputes?parcelId=${selected.parcelId?._id || selected.parcelId}&returnAuditId=${selected._id}`)} className="rounded-lg border border-brand-border px-3 py-2.5 text-sm font-semibold text-brand-text hover:bg-gray-50">Create dispute</button>
                <button disabled={saving} className="flex items-center gap-2 rounded-lg bg-brand-red px-4 py-2.5 text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-50"><ClipboardCheck size={16} />{saving ? 'Saving...' : 'Save inspection'}</button>
              </div>
            </div>
          </form> : <EmptyState title="Select a return" description="Choose an audit from the queue to review evidence and record its condition." />}
        </section>
      </div>
    </div>
  );
}
