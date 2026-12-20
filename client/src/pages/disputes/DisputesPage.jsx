import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { AlertCircle, FileText, Plus, Scale, Trash2 } from 'lucide-react';
import EmptyState from '../../components/common/EmptyState';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import evidenceService from '../../services/evidenceService';
import parcelService from '../../services/parcelService';
import disputeService from '../../services/disputeService';
import returnService from '../../services/returnService';

const statuses = ['Draft', 'Submitted', 'Under Courier Review', 'Settled', 'Rejected'];
const messageFrom = (error) => error.response?.data?.message || error.message || 'The request could not be completed.';

export default function DisputesPage() {
  const [searchParams] = useSearchParams();
  const [disputes, setDisputes] = useState([]);
  const [parcels, setParcels] = useState([]);
  const [returnAudits, setReturnAudits] = useState([]);
  const [evidence, setEvidence] = useState([]);
  const [selected, setSelected] = useState(null);
  const [evidenceIds, setEvidenceIds] = useState([]);
  const [form, setForm] = useState(() => ({
    parcelId: searchParams.get('parcelId') || '',
    reason: '',
    claimAmount: '',
    returnAuditId: searchParams.get('returnAuditId') || '',
  }));
  const [filter, setFilter] = useState('All');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  const load = async () => {
    setLoading(true);
    setError('');
    try {
      const [caseData, parcelData, returnData] = await Promise.all([
        disputeService.getDisputes(),
        parcelService.getParcels({ limit: 100, sortBy: 'createdAt', order: 'desc' }),
        returnService.getReturns(),
      ]);
      setDisputes(caseData.disputes || []);
      setParcels(parcelData.parcels || []);
      setReturnAudits(returnData.returns || []);
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { load(); }, []);

  const selectCase = async (item) => {
    setSelected(item);
    setEvidenceIds((item.evidenceIds || []).map((file) => String(file._id || file)));
    try {
      const result = await evidenceService.getParcelEvidence(item.parcelId?._id || item.parcelId);
      setEvidence(result.evidence || []);
      setError('');
    } catch (requestError) {
      setError(messageFrom(requestError));
    }
  };

  const createCase = async (event) => {
    event.preventDefault();
    setSaving(true);
    setError('');
    setNotice('');
    try {
      const result = await disputeService.createDispute({
        ...form,
        returnAuditId: form.returnAuditId || undefined,
        claimAmount: Number(form.claimAmount),
      });
      await load();
      const created = await disputeService.getDispute(result.dispute._id);
      await selectCase(created.dispute);
      setForm({ parcelId: '', reason: '', claimAmount: '', returnAuditId: '' });
      setNotice('Dispute dossier created.');
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setSaving(false);
    }
  };

  const saveCase = async (event) => {
    event.preventDefault();
    if (!selected) return;
    setSaving(true);
    setError('');
    setNotice('');
    try {
      const result = await disputeService.updateDispute(selected._id, {
        reason: selected.reason,
        claimAmount: Number(selected.claimAmount),
        status: selected.status,
        evidenceIds,
        note: selected.note || '',
      });
      await load();
      const updated = await disputeService.getDispute(result.dispute._id);
      await selectCase(updated.dispute);
      setNotice('Dispute dossier updated.');
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setSaving(false);
    }
  };

  const deleteCase = async () => {
    if (!selected || !window.confirm(`Delete dispute ${selected.caseCode}?`)) return;
    setSaving(true);
    setError('');
    try {
      await disputeService.deleteDispute(selected._id);
      setSelected(null);
      await load();
      setNotice('Dispute case deleted.');
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setSaving(false);
    }
  };

  const printDossier = () => window.print();
  const visibleDisputes = filter === 'All' ? disputes : disputes.filter((item) => item.status === filter);
  if (loading) return <LoadingSpinner fullPage text="Loading dispute cases..." />;

  return (
    <div className="mx-auto max-w-7xl space-y-6">
      <header className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
        <div><div className="flex items-center gap-2"><Scale className="text-brand-red" size={21} /><h1 className="font-heading text-2xl font-bold text-brand-text">Dispute cases</h1></div><p className="mt-1 text-sm text-brand-muted">Prepare evidence-backed courier claim dossiers and track their resolution.</p></div>
        <span className="rounded-full border border-brand-border bg-white px-3 py-1.5 text-xs font-semibold text-brand-text">{disputes.length} cases</span>
      </header>
      {error && <div role="alert" className="flex gap-2 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-700"><AlertCircle size={17} />{error}</div>}
      {notice && <div role="status" className="rounded-lg border border-emerald-200 bg-emerald-50 p-3 text-sm text-emerald-700">{notice}</div>}
      <div className="grid gap-6 lg:grid-cols-[minmax(280px,0.8fr)_minmax(0,1.6fr)]">
        <section className="space-y-4">
          <form onSubmit={createCase} className="space-y-3 rounded-xl border border-brand-border bg-white p-5 shadow-card">
            <h2 className="flex items-center gap-2 font-heading text-sm font-bold text-brand-text"><Plus size={17} className="text-brand-red" />Create claim dossier</h2>
            <label className="block text-xs font-semibold text-brand-muted">Parcel
              <select required value={form.parcelId} onChange={(event) => setForm({ ...form, parcelId: event.target.value, returnAuditId: '' })} className="mt-1 h-10 w-full rounded-lg border border-brand-border bg-white px-3 text-sm text-brand-text"><option value="">Select a parcel</option>{parcels.map((parcel) => <option key={parcel._id} value={parcel._id}>{parcel.parcelCode} · {parcel.courierCompany}</option>)}</select>
            </label>
            <label className="block text-xs font-semibold text-brand-muted">Related return audit (optional)
              <select value={form.returnAuditId} onChange={(event) => setForm({ ...form, returnAuditId: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border bg-white px-3 text-sm text-brand-text">
                <option value="">No return audit</option>
                {returnAudits.filter((audit) => (audit.parcelId?._id || audit.parcelId) === form.parcelId).map((audit) => <option key={audit._id} value={audit._id}>{audit.auditCode} · {audit.status}</option>)}
              </select>
            </label>
            <label className="block text-xs font-semibold text-brand-muted">Claim amount (PKR)<input required min="0" step="0.01" type="number" value={form.claimAmount} onChange={(event) => setForm({ ...form, claimAmount: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border px-3 text-sm text-brand-text" /></label>
            <label className="block text-xs font-semibold text-brand-muted">Claim reason<textarea required maxLength={1000} value={form.reason} onChange={(event) => setForm({ ...form, reason: event.target.value })} rows={3} placeholder="Describe the shortage, damage, or loss..." className="mt-1 w-full rounded-lg border border-brand-border px-3 py-2 text-sm text-brand-text" /></label>
            <button disabled={saving || !parcels.length} className="flex h-10 w-full items-center justify-center gap-2 rounded-lg bg-brand-red text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-50"><Plus size={16} />{saving ? 'Saving...' : 'Create dossier'}</button>
            {!parcels.length && <p className="text-xs text-brand-muted">Register a parcel before filing a claim.</p>}
          </form>
          <div className="overflow-hidden rounded-xl border border-brand-border bg-white shadow-card">
            <div className="flex items-center justify-between border-b border-brand-border p-4"><h2 className="text-xs font-bold uppercase tracking-wider text-brand-text">Case queue</h2><select aria-label="Filter dispute cases" value={filter} onChange={(event) => setFilter(event.target.value)} className="rounded-md border border-brand-border px-2 py-1 text-xs">{['All', ...statuses].map((status) => <option key={status}>{status}</option>)}</select></div>
            {visibleDisputes.length ? <div className="divide-y divide-brand-border">{visibleDisputes.map((item) => <button key={item._id} onClick={() => selectCase(item)} className={`w-full p-4 text-left hover:bg-gray-50 ${selected?._id === item._id ? 'bg-red-50/60 ring-1 ring-inset ring-brand-red/20' : ''}`}><span className="flex items-center justify-between gap-2"><span className="font-mono text-xs font-bold text-brand-text">{item.caseCode}</span><span className="text-[10px] font-semibold text-brand-muted">{item.status}</span></span><span className="mt-1 block text-xs text-brand-muted">{item.parcelId?.parcelCode} · {item.parcelId?.courierCompany}</span><span className="mt-1 block truncate text-xs text-brand-text">{item.reason}</span></button>)}</div> : <EmptyState title="No dispute cases" description="Create a dossier when you need to make a courier claim." />}
          </div>
        </section>
        <section className="rounded-xl border border-brand-border bg-white p-5 shadow-card sm:p-6">
          {selected ? <form onSubmit={saveCase} className="space-y-5">
            <div className="flex flex-wrap items-start justify-between gap-3 border-b border-brand-border pb-4"><div><p className="font-mono text-xs font-bold uppercase text-brand-red">{selected.caseCode}</p><h2 className="mt-1 font-heading text-lg font-bold text-brand-text">{selected.parcelId?.parcelCode || 'Courier claim dossier'}</h2><p className="text-xs text-brand-muted">{selected.parcelId?.courierCompany} · Tracking {selected.parcelId?.trackingNumber}</p></div><button type="button" onClick={deleteCase} disabled={saving} aria-label="Delete dispute case" className="rounded-lg border border-red-200 p-2 text-red-600 hover:bg-red-50"><Trash2 size={16} /></button></div>
            <label className="block text-xs font-semibold text-brand-muted">Claim description<textarea required value={selected.reason} onChange={(event) => setSelected({ ...selected, reason: event.target.value })} rows={3} className="mt-1 w-full rounded-lg border border-brand-border px-3 py-2 text-sm text-brand-text" /></label>
            <label className="block text-xs font-semibold text-brand-muted">Claim amount (PKR)<input required min="0" step="0.01" type="number" value={selected.claimAmount} onChange={(event) => setSelected({ ...selected, claimAmount: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border px-3 text-sm text-brand-text" /></label>
            <div><h3 className="mb-2 text-xs font-bold uppercase tracking-wider text-brand-text">Supporting evidence</h3>{evidence.length ? <div className="max-h-44 space-y-2 overflow-auto">{evidence.map((file) => <label key={file._id} className="flex items-center gap-2 rounded-lg border border-brand-border p-2 text-xs text-brand-text"><input type="checkbox" checked={evidenceIds.includes(String(file._id))} onChange={(event) => setEvidenceIds(event.target.checked ? [...evidenceIds, String(file._id)] : evidenceIds.filter((id) => id !== String(file._id)))} className="accent-red-600" /><span className="min-w-0 flex-1 truncate">{file.originalFilename}</span><span className="font-mono text-[10px] text-brand-muted">{file.sha256Hash?.slice(0, 12)}</span></label>)}</div> : <p className="text-xs text-brand-muted">No evidence is attached to this parcel.</p>}</div>
            <div><h3 className="mb-2 text-xs font-bold uppercase tracking-wider text-brand-text">Case activity</h3><div className="space-y-3">{(selected.timeline || []).slice().reverse().map((entry) => <div key={entry._id || entry.changedAt} className="flex items-start gap-2 text-xs"><span className="mt-1 h-2.5 w-2.5 flex-shrink-0 rounded-full bg-brand-red" /><div><strong className="text-brand-text">{entry.status}</strong><p className="text-brand-muted">{entry.note}</p><time className="text-[10px] text-brand-muted">{new Date(entry.changedAt).toLocaleString()}</time></div></div>)}</div></div>
            <div className="flex flex-wrap items-end justify-between gap-3 border-t border-brand-border pt-4"><label className="text-xs font-semibold text-brand-muted">Case status<select value={selected.status} onChange={(event) => setSelected({ ...selected, status: event.target.value })} className="mt-1 block rounded-lg border border-brand-border px-2 py-2 text-xs text-brand-text">{statuses.map((status) => <option key={status}>{status}</option>)}</select></label><div className="flex gap-2"><button type="button" onClick={printDossier} className="flex items-center gap-2 rounded-lg border border-brand-border px-3 py-2.5 text-sm font-semibold text-brand-text hover:bg-gray-50"><FileText size={16} />Print / PDF</button><button disabled={saving} className="rounded-lg bg-brand-red px-4 py-2.5 text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-50">{saving ? 'Saving...' : 'Save dossier'}</button></div></div>
          </form> : <EmptyState title="Select a case" description="Choose a dossier to review its supporting files and timeline." />}
        </section>
      </div>
    </div>
  );
}
