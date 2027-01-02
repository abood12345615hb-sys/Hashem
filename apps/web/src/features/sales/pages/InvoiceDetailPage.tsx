import { PrintButton } from '@/components/shared/PrintButton'
import { qtySum, useWeights } from '@/hooks/useWeights'
import { withCardTax } from '@/store/cart.store'
import { Qty, QtyInput } from '@/components/shared/Qty'
import { useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { ArrowRight, RotateCcw } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { withEmployees } from '@/lib/employeeNames'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { usePermission } from '@/hooks/usePermission'
import { useOpenShift, usePaymentMethods } from '@/hooks/useLookups'
import { useAuth } from '@/store/auth.store'
import { fmtDateTime, fmtMoney, fmtNum, round2 } from '@/lib/formatters'
import { SALE_STATUS } from '@/lib/status'
import { PageHeader } from '@/components/shared/PageHeader'
import { ReceiptModal, type ReceiptData } from '@/components/shared/Receipt'
import { DataTable, type Column } from '@/components/data/DataTable'
import { StatusBadge } from '@/components/ui/Badge'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { Input, Select, Field } from '@/components/ui/Field'
import { DetailSkeleton } from '@/components/ui/Skeleton'

export default function InvoiceDetailPage() {
  const weights = useWeights()
  const { id } = useParams()
  const qc = useQueryClient()
  const { can } = usePermission()
  const userId = useAuth((s) => s.session?.user.id)
  const { data: shift } = useOpenShift(userId)
  const { data: methods } = usePaymentMethods()
  const [receipt, setReceipt] = useState<ReceiptData | null>(null)
  const [returnOpen, setReturnOpen] = useState(false)
  const [qtys, setQtys] = useState<Record<string, number>>({})
  const [conds, setConds] = useState<Record<string, string>>({})
  const [method, setMethod] = useState('')
  const [reason, setReason] = useState('')
  const [busy, setBusy] = useState(false)

  const { data: inv, isLoading } = useQuery({
    queryKey: ['sales', 'detail', id],
    queryFn: async () => {
      const { data, error } = await supabase.from('sales_invoices')
        .select('*, branch:branches(name), customer:customers(name,phone), seller:employees!sold_by(full_name), items:sales_invoice_items(id,invoice_id,product_id,qty,unit_price,discount,tax_rate,line_total,created_at, product:products(name,barcode)), pays:sales_payments(amount,received_amount,method:payment_methods(name))')
        .eq('id', id!).single()
      if (error) throw error
      return (await withEmployees([data]))[0]
    },
  })

  // الكميات المرتجعة سابقاً لكل بند
  const { data: returned } = useQuery({
    queryKey: ['sales', 'returned', id],
    queryFn: async () => {
      const { data } = await supabase.from('sales_return_items').select('invoice_item_id,qty,sales_returns!inner(status,invoice_id)').eq('sales_returns.invoice_id', id!).eq('sales_returns.status', 'posted')
      const m: Record<string, number> = {}
      data?.forEach((r: any) => { m[r.invoice_item_id] = (m[r.invoice_item_id] ?? 0) + Number(r.qty) })
      return m
    },
  })

  // المرتجعات المرحّلة على الفاتورة (لإظهار الصافي والدفعات بعد المرتجعات)
  const { data: rets = [] } = useQuery({
    queryKey: ['sales', 'returns-of', id],
    queryFn: async () => {
      const { data, error } = await supabase.from('sales_returns')
        .select('id,return_no,return_date,refund_amount,credit_amount,method:payment_methods(name)')
        .eq('invoice_id', id!).eq('status', 'posted').order('return_date')
      if (error) throw error
      return (data ?? []) as unknown as { id: string; return_no: string; return_date: string; refund_amount: number; credit_amount: number; method: { name: string } | null }[]
    },
  })

  if (isLoading || !inv) return <DetailSkeleton />

  // قيمة المرتجع كاملة = refund_amount، منها ما خُصم من الآجل = credit_amount، والباقي رُدّ للعميل
  const returnsValue = rets.reduce((a, r) => a + Number(r.refund_amount), 0)
  const refundedCash = rets.reduce((a, r) => a + Number(r.refund_amount) - Number(r.credit_amount), 0)
  const netAfter = Number(inv.total) - returnsValue
  const paidAfter = Number(inv.paid_amount) - refundedCash

  // ضريبة المتبقي الآجل: تُضاف عند التحصيل؛ تفصيلها هنا للموظف، والفاتورة المطبوعة تكتب المتبقي شاملاً لها
  const creditTax = round2(withCardTax(Number(inv.remaining), Number(inv.credit_tax_rate)) - Number(inv.remaining))

  const toReceipt = (): ReceiptData => ({
    invoice_no: inv.invoice_no, invoice_date: inv.invoice_date, branch: inv.branch?.name, cashier: inv.seller?.full_name, customer: inv.customer?.name,
    items: inv.items.map((i: any) => ({ product_id: i.product_id, name: i.product?.name, qty: Number(i.qty), unit_price: Number(i.unit_price), line_total: Number(i.line_total) })),
    subtotal: Number(inv.subtotal), discount: Number(inv.discount), tax_amount: Number(inv.tax_amount), total: Number(inv.total),
    paid_amount: Number(inv.paid_amount), change_amount: Number(inv.change_amount), remaining: Number(inv.remaining),
    payments: inv.pays.map((p: any) => ({ method: p.method?.name, amount: Number(p.amount) })),
    note: inv.note, credit_tax: creditTax,
    ...(returnsValue > 0 ? { returns_total: returnsValue, refunded: refundedCash, net_after_returns: netAfter } : {}),
  })

  const submitReturn = async () => {
    const items = Object.entries(qtys).filter(([, q]) => q > 0).map(([invoice_item_id, qty]) => ({ invoice_item_id, qty, condition: conds[invoice_item_id] ?? 'resalable', reason }))
    if (!items.length) return toast.error('حدد كمية بند واحد على الأقل')
    setBusy(true)
    const { data, error } = await supabase.rpc('fn_post_sales_return', { p: { invoice_id: inv.id, refund_method_id: method || methods?.find((m) => m.is_cash)?.id, reason, items } })
    setBusy(false)
    if (error) return toast.error(errMsg(error))
    toast.success(`تم المرتجع ${data.return_no} — المسترد ${fmtMoney(data.refund_amount)}`)
    setReturnOpen(false); setQtys({}); setConds({})
    qc.invalidateQueries({ queryKey: ['sales'] })
  }

  const cols: Column<any>[] = [
    { key: 'p', header: 'المنتج', render: (i) => i.product?.name },
    { key: 'qty', header: 'الكمية', render: (i) => <Qty id={i.product_id} v={i.qty} /> },
    { key: 'unit_price', header: 'السعر', render: (i) => fmtMoney(i.unit_price) },
    { key: 'discount', header: 'الخصم', render: (i) => fmtMoney(i.discount) },
    { key: 'tax_rate', header: 'الضريبة %', render: (i) => fmtNum(i.tax_rate) },
    { key: 'line_total', header: 'الإجمالي', render: (i) => <b>{fmtMoney(i.line_total)}</b> },
    { key: 'ret', header: 'مرتجع', render: (i) => (returned?.[i.id] ? <Qty id={i.product_id} v={returned[i.id]} /> : '—') },
  ]

  const canReturn = can('returns', 'create') && inv.status !== 'cancelled' && inv.status !== 'returned'

  return (
    <>
      <PageHeader title={`فاتورة ${inv.invoice_no}`} subtitle={fmtDateTime(inv.invoice_date)}
        actions={<>
          <Link to="/sales" className="btn border border-stone-300 bg-surface text-stone-700"><ArrowRight className="h-4 w-4" /> رجوع</Link>
          <PrintButton module="sales" onClick={() => setReceipt(toReceipt())}>طباعة</PrintButton>
          {canReturn && <Button variant="danger" onClick={() => setReturnOpen(true)}><RotateCcw className="h-4 w-4" /> مرتجع</Button>}
        </>} />

      <div className="mb-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {[['الحالة', <StatusBadge key="s" map={SALE_STATUS} value={inv.status} />], ['الفرع', inv.branch?.name], ['العميل', inv.customer?.name ?? 'نقدي'], ['موظف البيع', inv.seller?.full_name ?? '—']].map(([l, v]: any) => (
          <div key={l} className="card p-3"><div className="text-xs text-stone-500">{l}</div><div className="mt-1 font-semibold">{v}</div></div>
        ))}
      </div>

      {inv.note && <div className="card mb-4 p-3 text-sm"><div className="text-xs text-stone-500">ملاحظة</div><div className="mt-1 whitespace-pre-line font-semibold">{inv.note}</div></div>}

      <DataTable columns={cols} rows={inv.items} footer={
        <tr>
          <td className="px-3 py-3 sm:px-4">إجمالي الكمية</td>
          <td className="px-3 py-3 text-base text-brand-800 sm:px-4">{qtySum(weights, inv.items)}</td>
          <td colSpan={3} />
          <td className="px-3 py-3 sm:px-4">{fmtMoney(inv.items.reduce((s: number, i: any) => s + Number(i.line_total), 0))}</td>
          <td />
        </tr>} />

      <div className="mt-4 grid gap-4 lg:grid-cols-2">
        <div className="card p-4">
          <h3 className="mb-2 text-sm font-bold">الدفعات</h3>
          {inv.pays.map((p: any, i: number) => <div key={i} className="flex justify-between py-1 text-sm"><span>{p.method?.name}</span><b>{fmtMoney(p.amount)}</b></div>)}
          {!inv.pays.length && <div className="text-sm text-stone-400">لا دفعات (بيع آجل)</div>}
          {rets.map((r) => (
            <div key={r.id}>
              {Number(r.refund_amount) - Number(r.credit_amount) > 0 && (
                <div className="flex justify-between py-1 text-sm text-red-700">
                  <span>مرتجع {r.return_no} — مُسترد{r.method?.name ? ` (${r.method.name})` : ''}<span className="ms-1 text-xs text-stone-400">{fmtDateTime(r.return_date)}</span></span>
                  <b dir="ltr">- {fmtMoney(Number(r.refund_amount) - Number(r.credit_amount))}</b>
                </div>
              )}
              {Number(r.credit_amount) > 0 && (
                <div className="flex justify-between py-1 text-sm text-amber-700">
                  <span>مرتجع {r.return_no} — خُصم من المتبقي (الآجل)</span>
                  <b dir="ltr">- {fmtMoney(r.credit_amount)}</b>
                </div>
              )}
            </div>
          ))}
          {refundedCash > 0 && <div className="mt-1 flex justify-between border-t pt-1 text-sm font-bold"><span>صافي المدفوع بعد المرتجعات</span><span>{fmtMoney(paidAfter)}</span></div>}
        </div>
        <div className="card space-y-1 p-4 text-sm">
          <div className="flex justify-between"><span>إجمالي الكمية</span><b>{qtySum(weights, inv.items)}</b></div>
          <div className="flex justify-between"><span>المجموع</span><span>{fmtMoney(inv.subtotal)}</span></div>
          <div className="flex justify-between"><span>الخصم</span><span>{fmtMoney(inv.discount)}</span></div>
          <div className="flex justify-between"><span>الضريبة</span><span>{fmtMoney(inv.tax_amount)}</span></div>
          {returnsValue > 0 ? (
            <>
              <div className="flex justify-between border-t pt-1"><span>صافي الفاتورة قبل المرتجعات</span><span>{fmtMoney(inv.total)}</span></div>
              <div className="flex justify-between text-red-700"><span>المرتجعات ({rets.length})</span><span dir="ltr">- {fmtMoney(returnsValue)}</span></div>
              <div className="flex justify-between border-t pt-1 text-base font-bold"><span>الصافي بعد المرتجعات</span><span>{fmtMoney(netAfter)}</span></div>
              <div className="flex justify-between"><span>المدفوع</span><span>{fmtMoney(inv.paid_amount)}</span></div>
              {refundedCash > 0 && <div className="flex justify-between text-red-700"><span>المُسترد للعميل</span><span dir="ltr">- {fmtMoney(refundedCash)}</span></div>}
              {refundedCash > 0 && <div className="flex justify-between font-semibold"><span>صافي المدفوع</span><span>{fmtMoney(paidAfter)}</span></div>}
            </>
          ) : (
            <>
              <div className="flex justify-between border-t pt-1 text-base font-bold"><span>الصافي</span><span>{fmtMoney(inv.total)}</span></div>
              <div className="flex justify-between"><span>المدفوع</span><span>{fmtMoney(inv.paid_amount)}</span></div>
            </>
          )}
          {Number(inv.remaining) > 0 && <div className="flex justify-between text-red-600"><span>المتبقي</span><b>{fmtMoney(inv.remaining)}</b></div>}
          {creditTax > 0 && <>
            <div className="flex justify-between text-amber-700"><span>الضريبة المحتسبة على الآجل (للعرض فقط)</span><b>{fmtMoney(creditTax)}</b></div>
            <div className="flex justify-between text-amber-700"><span>المطلوب عند التحصيل (مع الضريبة)</span><b>{fmtMoney(Number(inv.remaining) + creditTax)}</b></div>
          </>}
        </div>
      </div>

      <ReceiptModal data={receipt} onClose={() => setReceipt(null)} />

      <Modal open={returnOpen} onClose={() => setReturnOpen(false)} title="مرتجع من الفاتورة" size="lg"
        footer={<><Button variant="secondary" onClick={() => setReturnOpen(false)}>إلغاء</Button><Button variant="danger" loading={busy} disabled={!shift} onClick={submitReturn}>تنفيذ المرتجع</Button></>}>
        {!shift && <div className="mb-3 rounded-lg bg-amber-50 p-3 text-sm text-amber-800">يلزم فتح وردية لتنفيذ المرتجع (يُسجَّل المسترد في صندوق الوردية).</div>}
        <div className="space-y-2">
          {inv.items.map((i: any) => {
            const left = Number(i.qty) - (returned?.[i.id] ?? 0)
            return (
              <div key={i.id} className="grid grid-cols-[1fr_90px_130px] items-center gap-2 rounded-lg border border-cream-300 p-2 text-sm">
                <div>{i.product?.name}<div className="text-xs text-stone-400">المتاح للإرجاع: {fmtNum(left)}</div></div>
                <QtyInput id={i.product_id} max={left} disabled={left <= 0} placeholder="الكمية" value={qtys[i.id] || ''} onValue={(v) => setQtys({ ...qtys, [i.id]: v })} />
                <Select value={conds[i.id] ?? 'resalable'} onChange={(e) => setConds({ ...conds, [i.id]: e.target.value })}>
                  <option value="resalable">صالح للبيع</option><option value="damaged">تالف</option>
                </Select>
              </div>
            )
          })}
        </div>
        <div className="mt-4 grid gap-3 sm:grid-cols-2">
          <Field label="طريقة الاسترداد"><Select value={method} onChange={(e) => setMethod(e.target.value)}>
            <option value="">نقدي (افتراضي)</option>{methods?.map((m) => <option key={m.id} value={m.id}>{m.name}</option>)}</Select></Field>
          <Field label="سبب الإرجاع"><Input value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
        </div>
      </Modal>
    </>
  )
}
