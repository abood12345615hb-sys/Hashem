import { Qty, QtyInput } from '@/components/shared/Qty'
import { qtyText, useWeights } from '@/hooks/useWeights'
import { useRun } from '@/hooks/useRun'
import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { ArrowRight, Barcode, CheckCheck, PackageCheck, Send, Truck, X } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { withNames } from '@/lib/userNames'
import { toast } from '@/store/toast.store'
import { askConfirm } from '@/store/confirm.store'
import { useAuth } from '@/store/auth.store'
import { usePermission } from '@/hooks/usePermission'
import { fmtDateTime, fmtMoney } from '@/lib/formatters'
import { TRANSFER_STATUS } from '@/lib/status'
import { PageHeader } from '@/components/shared/PageHeader'
import { StatusBadge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Field'
import { ScanButton } from '@/components/shared/ScanButton'
import { DetailSkeleton } from '@/components/ui/Skeleton'

export default function TransferDetailPage() {
  const weights = useWeights()
  const exec = useRun()
  const { id } = useParams()
  const qc = useQueryClient()
  const { can, seesAllBranches, role, canReceiveTransfers } = usePermission()
  const myBranch = useAuth((s) => s.profile?.branch_id)
  const [received, setReceived] = useState<Record<string, number>>({})
  const [notes, setNotes] = useState<Record<string, string>>({})
  const [busy, setBusy] = useState(false)
  const [touched, setTouched] = useState<Record<string, boolean>>({})
  const [scan, setScan] = useState('')

  const { data: t, isLoading } = useQuery({
    queryKey: ['transfers', 'detail', id],
    queryFn: async () => {
      const { data, error } = await supabase.from('stock_transfers')
        .select('*, from_b:branches!from_branch_id(name), to_b:branches!to_branch_id(name,parent_branch_id), issuer:profiles!issued_by(full_name), receiver:profiles!received_by(full_name), items:stock_transfer_items(id,transfer_id,product_id,qty_sent,qty_received,wholesale_price,diff_qty,diff_note,created_at,layer_id,lot_price, product:products(name,barcode,sku))')
        .eq('id', id!).single()
      if (error) throw error
      return (await withNames<any>([data], { issuer: 'issued_by', receiver: 'received_by' }))[0]
    },
  })

  useEffect(() => {
    // عند الاستلام تبدأ الكميات من صفر: يطابقها المستلم بالمسح أو بالإدخال صنفاً صنفاً
    if (t) {
      const open = ['issued', 'in_transit'].includes(t.status)
      setReceived(Object.fromEntries(t.items.map((i: any) => [i.id, open ? 0 : Number(i.qty_received ?? i.qty_sent)])))
      setTouched({})
    }
  }, [t])

  if (isLoading || !t) return <DetailSkeleton />

  const refresh = () => { qc.invalidateQueries({ queryKey: ['transfers'] }); qc.invalidateQueries({ queryKey: ['requests'] }) }
  const run = async (fn: string, args: Record<string, any>, ok: string) => {
    setBusy(true)
    await exec(supabase.rpc(fn, args), { success: ok, done: refresh })
    setBusy(false)
  }

  const canIssue = can('transfers', 'approve') && t.status === 'created'
  const canCancel = (can('transfers', 'cancel') || can('transfers', 'approve')) && t.status === 'created'
  const cancel = async () => {
    if (await askConfirm({ title: 'إلغاء التحويل؟', description: 'لم تُصرف البضاعة بعد. الإلغاء يفك حجز كمياتها ولا يغيّر المخزون.', confirmLabel: 'إلغاء التحويل', cancelLabel: 'رجوع', tone: 'danger' }))
      await run('fn_cancel_transfer', { p_transfer: t.id }, 'أُلغي التحويل وعادت كمياته متاحة')
  }
  const canTransit = can('transfers', 'update') && t.status === 'issued' && (seesAllBranches || myBranch === t.from_branch_id)
  // الاستلام: مدير الفرع (فرعه وبوثاته) أو مدير المخزن فقط — لا مدير النظام ولا الإدارة الرئيسية
  const canReceive = ['issued', 'in_transit'].includes(t.status) && canReceiveTransfers
    && (role === 'warehouse_manager' || myBranch === t.to_branch_id || myBranch === t.to_b?.parent_branch_id)
  const receiving = canReceive
  const allChecked = t.items.every((i: any) => touched[i.id])
  const needNote = t.items.some((i: any) => Number(i.qty_sent) !== (received[i.id] ?? 0) && !(notes[i.id] ?? '').trim())

  const onScan = (raw: string) => {
    const code = raw.trim()
    if (!code) return
    const it = t.items.find((i: any) => i.product?.barcode === code || i.product?.sku === code)
    if (!it) return toast.error('هذا الباركود ليس ضمن أصناف هذا التحويل')
    const cur = received[it.id] ?? 0
    if (cur >= Number(it.qty_sent)) return toast.error(`«${it.product?.name}» مكتمل: المرسل ${qtyText(weights, it.product_id, it.qty_sent)}`)
    setReceived((r) => ({ ...r, [it.id]: cur + 1 }))
    setTouched((x) => ({ ...x, [it.id]: true }))
    setScan('')
  }
  const matchAll = () => {
    setReceived(Object.fromEntries(t.items.map((i: any) => [i.id, Number(i.qty_sent)])))
    setTouched(Object.fromEntries(t.items.map((i: any) => [i.id, true])))
  }

  const receive = () => {
    if (!allChecked) return toast.error('طابِق كل الأصناف (امسح الباركود أو أدخل الكمية) قبل تأكيد الاستلام')
    if (needNote) return toast.error('اكتب سبب الاختلاف للأصناف التي تختلف كميتها')
    const items = t.items.map((i: any) => ({ item_id: i.id, qty_received: received[i.id] ?? 0, diff_note: notes[i.id] || null }))
    run('fn_receive_transfer', { p_transfer: t.id, p_items: items }, 'تم تأكيد الاستلام')
  }

  return (
    <>
      <PageHeader title={`تحويل ${t.transfer_no}`} subtitle={`${t.from_b?.name} ← ${t.to_b?.name}`}
        actions={<><Link to="/transfers" className="btn border border-stone-300 bg-surface text-stone-700"><ArrowRight className="h-4 w-4" /> رجوع</Link>
          <StatusBadge map={TRANSFER_STATUS} value={t.status} /></>} />

      <div className="mb-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {[['قيمة البضاعة (جملة)', fmtMoney(t.total_wholesale_value)], ['تاريخ التحويل', fmtDateTime(t.created_at)],
          ['صرفه', t.issuer?.full_name ?? '—'], ['استلمه', t.receiver ? `${t.receiver.full_name} · ${fmtDateTime(t.received_at)}` : '—']].map(([l, v]) => (
          <div key={l} className="card p-3"><div className="text-xs text-stone-500">{l}</div><div className="mt-1 font-semibold">{v}</div></div>
        ))}
      </div>

      {receiving && (
        <div className="card mb-4 flex flex-wrap items-center gap-2 p-3">
          <Barcode className="h-5 w-5 text-brand-500" />
          <Input dir="ltr" autoFocus placeholder="امسح باركود الصنف (قارئ USB أو الكاميرا) ثم Enter" className="min-w-0 flex-1" value={scan}
            onChange={(e) => setScan(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); onScan(scan) } }} />
          <ScanButton title="مسح باركود الصنف" onScan={onScan} />
          <Button variant="secondary" onClick={matchAll}><CheckCheck className="h-4 w-4" /> مطابقة الكل</Button>
        </div>
      )}
      <div className="card overflow-x-auto">
        <table className="w-full text-sm">
          <thead className="bg-cream-200 text-xs text-brand-700"><tr>
            <th className="px-3 py-2.5 text-start">المنتج</th><th className="px-3 text-start">المرسل</th><th className="px-3 text-start">المستلم فعلياً</th>
            <th className="px-3 text-start">الفرق</th><th className="px-3 text-start">سعر الجملة</th><th className="px-3 text-start">ملاحظة</th></tr></thead>
          <tbody className="divide-y divide-cream-200">
            {t.items.map((i: any) => {
              const rec = receiving ? (received[i.id] ?? 0) : Number(i.qty_received ?? i.qty_sent)
              const diff = Number(i.qty_sent) - rec
              return (
                <tr key={i.id}>
                  <td className="px-3 py-2.5 font-semibold">{receiving && touched[i.id] && <span className="me-1 text-emerald-600">✓</span>}{i.product?.name}{i.lot_price != null && can('pricing', 'view') && <div className="text-[11px] font-normal text-gold-700">دفعة بسعر شراء {fmtMoney(i.lot_price)}</div>}</td>
                  <td className="px-3"><Qty id={i.product_id} v={i.qty_sent} /></td>
                  <td className="px-3">{receiving
                    ? <QtyInput id={i.product_id} max={Number(i.qty_sent)} className="!w-24" value={received[i.id] ?? 0} onValue={(v) => { setReceived({ ...received, [i.id]: Math.max(0, v) }); setTouched({ ...touched, [i.id]: true }) }} />
                    : (i.qty_received == null ? '—' : <Qty id={i.product_id} v={i.qty_received} />)}</td>
                  <td className={`px-3 font-semibold ${diff !== 0 && (receiving || i.qty_received != null) ? 'text-red-600' : 'text-stone-400'}`}>{receiving || i.qty_received != null ? <Qty id={i.product_id} v={diff} /> : '—'}</td>
                  <td className="px-3">{fmtMoney(i.wholesale_price)}</td>
                  <td className="px-3">{receiving && diff !== 0
                    ? <Input placeholder="سبب الاختلاف" value={notes[i.id] ?? ''} onChange={(e) => setNotes({ ...notes, [i.id]: e.target.value })} />
                    : (i.diff_note ?? '')}</td>
                </tr>
              )
            })}
          </tbody>
        </table>
        <div className="flex flex-wrap justify-end gap-2 border-t border-cream-200 p-3">
          {canCancel && <Button variant="secondary" loading={busy} onClick={cancel}><X className="h-4 w-4" /> إلغاء التحويل</Button>}
          {canIssue && <Button loading={busy} onClick={() => run('fn_issue_transfer', { p_transfer: t.id }, 'تم صرف البضاعة من المخزن')}><Send className="h-4 w-4" /> صرف البضاعة</Button>}
          {canTransit && <Button variant="secondary" loading={busy} onClick={() => run('fn_set_transfer_in_transit', { p_transfer: t.id }, 'التحويل قيد النقل')}><Truck className="h-4 w-4" /> قيد النقل</Button>}
          {canReceive && <Button variant="success" loading={busy} disabled={!allChecked} onClick={receive}><PackageCheck className="h-4 w-4" /> تأكيد الاستلام</Button>}
        </div>
      </div>
    </>
  )
}
