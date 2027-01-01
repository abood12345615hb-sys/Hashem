import { qtyText, useWeights, weightsNow } from '@/hooks/useWeights'
import { useMemo, useState } from 'react'
import { Link, Navigate, useParams } from 'react-router-dom'
import { useQuery } from '@tanstack/react-query'
import { ArrowRight, FileSpreadsheet, Play, Printer } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { toast } from '@/store/toast.store'
import { useAuth } from '@/store/auth.store'
import { usePermission } from '@/hooks/usePermission'
import { useCompany } from '@/hooks/useLookups'
import { fmtDate, fmtDateTime, fmtMoney, fmtNum, toISODate } from '@/lib/formatters'
import { PageHeader } from '@/components/shared/PageHeader'
import { BranchSelect } from '@/components/shared/BranchSelect'
import { Button } from '@/components/ui/Button'
import { Field, Input, Select } from '@/components/ui/Field'
import { REPORTS, type ReportCol, type ReportCtx } from '../definitions'
import { exportRowsToXlsx } from '@/lib/exportXlsx'
import { TableSkeleton } from '@/components/ui/Skeleton'
import { t } from '@/lib/i18n'
import { normText } from '@/lib/search'
import { enumAr } from '@/lib/status'

const raw = (r: any, c: ReportCol) => (c.value ? c.value(r) : r[c.key])
const show = (r: any, c: ReportCol) => {
  const v = raw(r, c)
  if (v == null || v === '') return '—'
  if (c.type === 'money') return fmtMoney(v)
  if (c.type === 'num') return /qty/.test(c.key) ? qtyText(weightsNow(), r.product_id, v) : fmtNum(v)
  if (c.type === 'date') return fmtDate(v)
  if (c.type === 'datetime') return fmtDateTime(v)
  return enumAr(v)
}

/** key={code}: عند التنقل بين تقريرين تُصفَّر الفلاتر والنتائج بدل أن تبقى من التقرير السابق */
export default function ReportViewerPage() {
  const { code } = useParams()
  return <ReportViewer key={code} />
}

function ReportViewer() {
  const { code } = useParams()
  const def = REPORTS.find((r) => r.code === code)
  const canCost = usePermission().can('costs', 'view')
  const { can, seesAllBranches, canSeeProfit } = usePermission()
  const myBranch = useAuth((s) => s.profile?.branch_id) ?? ''
  const { data: company } = useCompany()
  useWeights() // كميات منتجات الوزن تظهر بالجرام
  const [ctx, setCtx] = useState<ReportCtx>({
    from: toISODate(new Date(new Date().getFullYear(), new Date().getMonth(), 1)), to: toISODate(new Date()),
    branch: seesAllBranches ? '' : myBranch, supplier: '', customer: '', q: '', kind: def?.kinds?.options[0]?.[0] ?? '',
  })
  const [run, setRun] = useState<ReportCtx | null>(null)

  const suppliers = useQuery({ queryKey: ['rep-suppliers'], enabled: !!def?.needs?.includes('supplier'), queryFn: async () => (await supabase.from('suppliers').select('id,name,phone,tax_number').order('name')).data ?? [] })
  const customers = useQuery({ queryKey: ['rep-customers'], enabled: !!def?.needs?.includes('customer'), queryFn: async () => (await supabase.from('customers').select('id,name,phone').order('name').limit(1000)).data ?? [] })

  const { data, isFetching, error } = useQuery({
    queryKey: ['report', code, run], enabled: !!def && !!run,
    queryFn: async () => {
      const rows = await def!.fetch(run!)
      return def!.filter ? rows.filter((r) => def!.filter!(r, run!)) : rows
    },
  })

  // الأعمدة والإجماليات حسب الحالة المعروضة فعلاً (وليس المختارة بعد)
  const shownKind = (run ?? ctx).kind
  const cols = (def?.colsFor ? def.colsFor(shownKind) : def?.cols ?? []).filter((c) => !c.cost || canCost)
  const totalKeys = (def?.totalsFor ? def.totalsFor(shownKind) : def?.totals) ?? []
  const kindLabel = def?.kinds?.options.find((o) => o[0] === run?.kind)?.[1]
  const party = run && def?.needs?.includes('supplier') ? suppliers.data?.find((x: any) => x.id === run.supplier)
    : run && def?.needs?.includes('customer') ? customers.data?.find((x: any) => x.id === run.customer) : undefined
  const partyLabel = def?.needs?.includes('supplier') ? 'المورد' : 'العميل'


  // تغيّر الفلتر بعد العرض: تُمنع الطباعة والتصدير حتى يُعاد العرض
  const stale = !!run && JSON.stringify(run) !== JSON.stringify(ctx)

  const totals = useMemo(() => {
    const t: Record<string, number> = {}
    totalKeys.forEach((k) => { t[k] = (data ?? []).reduce((s, r) => s + Number(r[k] ?? 0), 0) })
    return t
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [data, def, shownKind])

  // أعمدة الرصيد الختامي: قيمة آخر صف
  const lasts: Record<string, number> = {}
  ;(def?.lastOf ?? []).forEach((k) => { const l = data?.[data.length - 1]; if (l) lasts[k] = Number(l[k] ?? 0) })

  if (!def) return <Navigate to="/reports" replace />
  if (!can('reports', 'view')) return null
  if (def.profit && !canSeeProfit) return <Navigate to="/reports" replace />

  const submit = () => {
    if (def.needs?.includes('branch') && !ctx.branch) return toast.error('اختر الفرع')
    if (def.needs?.includes('supplier') && !ctx.supplier) return toast.error('اختر المورد')
    if (def.needs?.includes('customer') && !ctx.customer) return toast.error('اختر العميل')
    setRun({ ...ctx })
  }

  const exportCsv = () => {
    if (!data?.length) return toast.error('لا بيانات للتصدير')
    const headers = cols.map((c) => t(c.header))
    const rows: (string | number)[][] = data.map((r) => cols.map((c) => t(enumAr(raw(r, c) ?? ''))))
    if (totalKeys.length) rows.push(cols.map((c, i) => (i === 0 ? 'الإجمالي' : (c.key in totals ? totals[c.key] : c.key in lasts ? lasts[c.key] : ''))))
    const who = party ? `-${String((party as any).name).replace(/[\/:*?"<>|\s]+/g, '_')}` : ''
    exportRowsToXlsx(`${def.code}${who}-${ctx.from}_${ctx.to}`, headers, rows)
  }

  const canExport = can('reports', 'export'), canPrint = can('reports', 'print')

  return (
    <>
      <PageHeader title={def.title} subtitle={def.desc}
        actions={<Link to="/reports" className="btn border border-cream-400 bg-surface text-brand-700 no-print"><ArrowRight className="h-4 w-4" /> كل التقارير</Link>} />

      <div className="card no-print mb-5 grid gap-3 p-4 sm:grid-cols-2 lg:grid-cols-5">
        {!def.noDates && <><Field label="من تاريخ"><Input type="date" value={ctx.from} onChange={(e) => setCtx({ ...ctx, from: e.target.value })} /></Field>
          <Field label="إلى تاريخ"><Input type="date" value={ctx.to} onChange={(e) => setCtx({ ...ctx, to: e.target.value })} /></Field></>}
        {(seesAllBranches || def.needs?.includes('branch')) && <Field label={def.needs?.includes('branch') ? 'الفرع *' : 'الفرع'}>
          <BranchSelect includeAll={!def.needs?.includes('branch')} value={ctx.branch} onChange={(v) => setCtx({ ...ctx, branch: v })} /></Field>}
        {def.search && <Field label={def.search}><Input type="search" value={ctx.q} placeholder={`بحث: ${def.search}`} onChange={(e) => setCtx({ ...ctx, q: e.target.value })} onKeyDown={(e) => { if (e.key === 'Enter') submit() }} /></Field>}
        {def.kinds && <Field label={def.kinds.label}><Select value={ctx.kind} onChange={(e) => setCtx({ ...ctx, kind: e.target.value })}>{def.kinds.options.map(([v, l]) => <option key={v} value={v}>{l}</option>)}</Select></Field>}
        {def.needs?.includes('supplier') && <Field label="المورد *"><Select value={ctx.supplier} onChange={(e) => setCtx({ ...ctx, supplier: e.target.value })}><option value="">— اختر —</option>{suppliers.data?.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}</Select></Field>}
        {def.needs?.includes('customer') && <Field label="العميل *"><Select value={ctx.customer} onChange={(e) => setCtx({ ...ctx, customer: e.target.value })}><option value="">— اختر —</option>{customers.data?.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}</Select></Field>}
        <div className="flex items-end gap-2">
          <Button variant="gold" onClick={submit}><Play className="h-4 w-4" /> عرض</Button>
          {canPrint && <Button variant="secondary" disabled={!data?.length || stale} onClick={() => window.print()} title="للتصدير PDF اختر «حفظ كـ PDF» من نافذة الطباعة"><Printer className="h-4 w-4" /> PDF / طباعة</Button>}
          {canExport && <Button variant="secondary" disabled={!data?.length || stale} onClick={exportCsv}><FileSpreadsheet className="h-4 w-4" /> Excel</Button>}
        </div>
      </div>

      {!run ? <div className="card p-16 text-center text-brand-300">حدّد الفلاتر ثم اضغط «عرض»</div>
        : isFetching ? <TableSkeleton rows={8} cols={6} />
        : error ? <div className="card p-8 text-center text-red-700">تعذر تحميل التقرير: {(error as any).message}</div>
        : (
          <div id="report-print" className="card overflow-x-auto">
            <div className="border-b-2 border-gold-500 px-5 py-3">
              <div className="flex items-center justify-between"><span className="flex items-center gap-2">{company?.logo_url && <img src={company.logo_url} alt="" className="h-10 w-10 object-contain" />}<b className="text-brand-800">{company?.name ?? 'هاشم للطيب والعطور'}</b></span><span className="text-xs text-brand-400">{fmtDateTime(new Date())}</span></div>
              <div className="text-sm font-semibold">{def.title}{!def.noDates && <span className="font-normal text-brand-400"> · من {fmtDate(run.from)} إلى {fmtDate(run.to)}</span>}</div>
              {party && <div className="mt-1 text-sm"><span className="text-brand-400">{partyLabel}: </span><b className="text-brand-800">{(party as any).name}</b>
                {(party as any).phone && <span className="text-brand-500"> — رقم {partyLabel}: <bdi dir="ltr">{(party as any).phone}</bdi></span>}
                {(party as any).tax_number && <span className="text-brand-500"> — الرقم الضريبي: <bdi dir="ltr">{(party as any).tax_number}</bdi></span>}</div>}
              {(kindLabel && run.kind !== (def.kinds?.options[0]?.[0] ?? '')) || normText(run.q) ? (
                <div className="mt-1 text-xs text-brand-500">
                  {kindLabel && run.kind !== (def.kinds?.options[0]?.[0] ?? '') && <span>{def.kinds?.label}: <b>{kindLabel}</b></span>}
                  {normText(run.q) ? <span>{kindLabel && run.kind !== (def.kinds?.options[0]?.[0] ?? '') ? ' · ' : ''}{def.search}: <b>{run.q}</b></span> : null}
                </div>) : null}
            </div>
            <table className="w-full text-sm">
              <thead className="bg-cream-200 text-xs text-brand-700"><tr>{cols.map((c) => <th key={c.key} className="whitespace-nowrap px-3 py-2.5 text-start">{c.header}</th>)}</tr></thead>
              <tbody className="divide-y divide-cream-200">
                {data?.map((r, i) => <tr key={i}>{cols.map((c) => <td key={c.key} className="px-3 py-2">{show(r, c)}</td>)}</tr>)}
                {!data?.length && <tr><td colSpan={cols.length} className="p-10 text-center text-brand-300">لا توجد بيانات في هذه الفترة</td></tr>}
              </tbody>
              {!!totalKeys.length && !!data?.length && (
                <tfoot className="bg-cream-100 font-bold"><tr>
                  {cols.map((c, i) => <td key={c.key} className="px-3 py-2.5">{i === 0 ? `الإجمالي (${data.length})` : c.key in totals ? (c.type === 'money' ? fmtMoney(totals[c.key]) : fmtNum(totals[c.key])) : c.key in lasts ? fmtMoney(lasts[c.key]) : ''}</td>)}
                </tr></tfoot>
              )}
            </table>
          </div>
        )}
    </>
  )
}
