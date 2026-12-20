import React, { useEffect, useState } from 'react';
import { AlertCircle, BarChart3, Download, FileSpreadsheet, Printer, ShieldCheck } from 'lucide-react';
import LoadingSpinner from '../../components/common/LoadingSpinner';
import reportService from '../../services/reportService';

const today = new Date();
const monthAgo = new Date(today.getTime() - 29 * 24 * 60 * 60 * 1000);
const messageFrom = (error) => error.response?.data?.message || error.message || 'The report could not be loaded.';
const percent = (value) => `${Number(value || 0).toFixed(1)}%`;

export default function ReportsPage() {
  const [filters, setFilters] = useState({
    from: monthAgo.toISOString().slice(0, 10),
    to: today.toISOString().slice(0, 10),
    courier: 'All',
  });
  const [report, setReport] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const generate = async (event) => {
    if (event) event.preventDefault();
    setLoading(true);
    setError('');
    try {
      const result = await reportService.getSummary(filters);
      setReport(result.report);
    } catch (requestError) {
      setError(messageFrom(requestError));
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { generate(); }, []);

  const exportCsv = async () => {
    setError('');
    try {
      const blob = await reportService.exportParcels(filters);
      const url = URL.createObjectURL(blob);
      const anchor = document.createElement('a');
      anchor.href = url;
      anchor.download = 'parcelproof-parcels.csv';
      anchor.click();
      URL.revokeObjectURL(url);
    } catch (requestError) {
      setError(messageFrom(requestError));
    }
  };

  if (loading && !report) return <LoadingSpinner fullPage text="Generating reports..." />;

  return (
    <div className="mx-auto max-w-7xl space-y-6">
      <header className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center"><div><div className="flex items-center gap-2"><BarChart3 className="text-brand-red" size={21} /><h1 className="font-heading text-2xl font-bold text-brand-text">Reports & analytics</h1></div><p className="mt-1 text-sm text-brand-muted">Live shipment, evidence, and claim metrics from your ParcelProof records.</p></div><div className="flex gap-2"><button onClick={exportCsv} disabled={!report} className="flex items-center gap-2 rounded-lg border border-brand-border bg-white px-3 py-2 text-xs font-semibold text-brand-text hover:bg-gray-50 disabled:opacity-50"><FileSpreadsheet size={15} />Export CSV</button><button onClick={() => window.print()} disabled={!report} className="flex items-center gap-2 rounded-lg bg-brand-red px-3 py-2 text-xs font-semibold text-white hover:bg-red-700 disabled:opacity-50"><Printer size={15} />Print / PDF</button></div></header>
      {error && <div role="alert" className="flex gap-2 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-700"><AlertCircle size={17} />{error}</div>}
      <form onSubmit={generate} className="grid gap-3 rounded-xl border border-brand-border bg-white p-4 shadow-card sm:grid-cols-[1fr_1fr_1fr_auto] sm:items-end">
        <label className="text-xs font-semibold text-brand-muted">From<input type="date" value={filters.from} onChange={(event) => setFilters({ ...filters, from: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border px-3 text-sm text-brand-text" /></label>
        <label className="text-xs font-semibold text-brand-muted">To<input type="date" value={filters.to} onChange={(event) => setFilters({ ...filters, to: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border px-3 text-sm text-brand-text" /></label>
        <label className="text-xs font-semibold text-brand-muted">Courier<select value={filters.courier} onChange={(event) => setFilters({ ...filters, courier: event.target.value })} className="mt-1 h-10 w-full rounded-lg border border-brand-border bg-white px-3 text-sm text-brand-text">{['All', 'TCS', 'Leopards', 'M&P', 'Pakistan Post', 'Other'].map((courier) => <option key={courier}>{courier}</option>)}</select></label>
        <button disabled={loading} className="h-10 rounded-lg bg-brand-red px-5 text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-50">{loading ? 'Generating...' : 'Generate report'}</button>
      </form>
      {report && <>
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          {[
            ['Shipments', report.totalParcels, `${report.deliveredParcels} delivered · ${percent(report.deliveryRate)} delivery rate`, <BarChart3 size={19} />],
            ['Declared value', `PKR ${Number(report.declaredValue || 0).toLocaleString()}`, 'Value of filtered shipments', <span className="font-mono text-sm">₨</span>],
            ['Evidence coverage', percent(report.evidenceCoverage), `${report.totalEvidence} evidence files across your account`, <ShieldCheck size={19} />],
            ['Dispute resolution', percent(report.disputeSettlementRate), `${report.settledDisputes} settled of ${report.disputeCases} cases`, <span className="text-lg">✓</span>],
          ].map(([label, value, caption, icon]) => <article key={label} className="rounded-xl border border-brand-border bg-white p-5 shadow-card"><div className="flex items-center justify-between text-xs font-bold uppercase tracking-wider text-brand-muted"><span>{label}</span><span className="text-brand-red">{icon}</span></div><p className="mt-3 font-heading text-2xl font-extrabold text-brand-text">{value}</p><p className="mt-1 text-xs text-brand-muted">{caption}</p></article>)}
        </div>
        <section className="overflow-hidden rounded-xl border border-brand-border bg-white shadow-card">
          <div className="border-b border-brand-border p-5"><h2 className="font-heading text-sm font-bold text-brand-text">Courier performance</h2><p className="mt-1 text-xs text-brand-muted">Delivery rates are calculated from the filtered shipment records.</p></div>
          <div className="overflow-x-auto"><table className="w-full min-w-[560px] text-left text-sm"><thead className="bg-gray-50 text-xs uppercase tracking-wider text-brand-muted"><tr><th className="px-5 py-3">Courier</th><th className="px-5 py-3">Shipments</th><th className="px-5 py-3">Delivered</th><th className="px-5 py-3">Delivery rate</th><th className="px-5 py-3">Declared value</th></tr></thead><tbody className="divide-y divide-brand-border">{Object.entries(report.byCourier || {}).map(([name, item]) => <tr key={name}><td className="px-5 py-3 font-semibold text-brand-text">{name}</td><td className="px-5 py-3 text-brand-muted">{item.parcels}</td><td className="px-5 py-3 text-brand-muted">{item.delivered}</td><td className="px-5 py-3 font-semibold text-brand-text">{percent(item.deliveryRate)}</td><td className="px-5 py-3 text-brand-muted">PKR {Number(item.declaredValue || 0).toLocaleString()}</td></tr>)}</tbody></table></div>
          {!Object.keys(report.byCourier || {}).length && <p className="p-8 text-center text-sm text-brand-muted">No shipment data matches this period and courier.</p>}
        </section>
        <section className="rounded-xl border border-brand-border bg-white p-5 shadow-card"><h2 className="font-heading text-sm font-bold text-brand-text">Shipment status</h2><div className="mt-4 grid gap-2 sm:grid-cols-3">{Object.entries(report.byStatus || {}).map(([status, count]) => <div key={status} className="flex items-center justify-between rounded-lg bg-gray-50 px-4 py-3 text-sm"><span className="text-brand-muted">{status}</span><strong className="text-brand-text">{count}</strong></div>)}</div><p className="mt-3 text-xs text-brand-muted">{report.returnAudits} return audits recorded. All displayed values are computed from your stored records.</p></section>
      </>}
    </div>
  );
}
