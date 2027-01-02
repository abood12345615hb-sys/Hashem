import { qtySum, qtyText, useWeights } from '@/hooks/useWeights'
import { useEffect, useRef, useState } from 'react'
import JsBarcode from 'jsbarcode'
import { CheckCircle2, Printer, Share2 } from 'lucide-react'
import clsx from 'clsx'
import { fmtDateTime, fmtMoney } from '@/lib/formatters'
import { Button } from '@/components/ui/Button'
import { Modal } from '@/components/ui/Modal'
import { useCompany, useSetting } from '@/hooks/useLookups'
import { usePermission } from '@/hooks/usePermission'
import { buildPdf, preloadShare, shareFile } from '@/lib/sharePdf'
import { isNative } from '@/lib/platform'
import { toast } from '@/store/toast.store'
import { printArea } from '@/lib/printReceipt'

export interface ReceiptData {
  invoice_no: string; invoice_date: string; branch?: string; cashier?: string; customer?: string
  items: { product_id?: string; name: string; qty: number; unit_price: number; line_total: number }[]
  subtotal: number; discount: number; tax_amount: number; total: number
  paid_amount: number; change_amount: number; remaining: number
  payments?: { method: string; amount: number }[]
  note?: string | null
  /** بعد المرتجعات (إن وُجدت): قيمة المرتجعات، والمبلغ المُسترد للعميل، وصافي الفاتورة بعدها */
  returns_total?: number; refunded?: number; net_after_returns?: number
  /** ضريبة المتبقي الآجل: لا تدخل صافي الفاتورة، وتُضاف إلى سطر المتبقي المطبوع لأن العميل يدفعها عند السداد */
  credit_tax?: number
}

/**
 * معاينة الإيصال. مع animate=true تظهر طابعة تُخرج الإيصال تدريجياً
 * ثم تتحول الحالة إلى «اكتملت العملية» (يُستخدم بعد إتمام البيع في نقطة البيع).
 */
export function ReceiptModal({ data, onClose, animate = false }: { data: ReceiptData | null; onClose: () => void; animate?: boolean }) {
  const weights = useWeights()
  const { data: company } = useCompany()
  const { data: printCfg } = useSetting<{ paper?: string }>('invoice.print', { paper: '80mm' })
  const a4 = printCfg?.paper === 'A4'
  const { can, role } = usePermission()
  const canHide = role === 'super_admin' || role === 'accountant' || can('costs', 'view')
  const [noPrice, setNoPrice] = useState(false)
  const [sharing, setSharing] = useState(false)
  const [done, setDone] = useState(!animate)
  const barcodeRef = useRef<SVGSVGElement | null>(null)
  const pdfRef = useRef<{ key: string; file: File } | null>(null)
  const [ready, setReady] = useState(false) // الملف جاهز وينتظر ضغطة المشاركة

  useEffect(() => { if (data) preloadShare() }, [!!data]) // eslint-disable-line
  useEffect(() => { pdfRef.current = null; setReady(false) }, [data, noPrice, a4])

  useEffect(() => {
    setDone(!animate)
    if (!animate || !data) return
    const t = setTimeout(() => setDone(true), 2500)
    return () => clearTimeout(t)
  }, [animate, data?.invoice_no]) // eslint-disable-line

  useEffect(() => {
    if (a4 || !data || !barcodeRef.current) return
    try { JsBarcode(barcodeRef.current, data.invoice_no, { format: 'CODE128', height: 40, width: 1.6, margin: 0, displayValue: false, lineColor: '#3d2610', background: 'transparent' })
      // يتمدد الباركود بعرض الإيصال (متجه) بدل عرض ثابت قد يتجاوز الورق
      const svg = barcodeRef.current, w = svg.getAttribute('width'), h = svg.getAttribute('height')
      if (w && h) { svg.setAttribute('viewBox', `0 0 ${parseFloat(w)} ${parseFloat(h)}`); svg.setAttribute('preserveAspectRatio', 'none'); svg.removeAttribute('width'); svg.removeAttribute('height') } } catch { /* رقم فاتورة غير صالح للباركود */ }
  }, [a4, data?.invoice_no]) // eslint-disable-line

  if (!data) return null

  const share = async () => {
    const key = `${data.invoice_no}|${noPrice}|${a4}`
    setSharing(true)
    try {
      if (pdfRef.current?.key !== key) pdfRef.current = { key, file: await buildPdf('print-area', `invoice-${data.invoice_no}`, a4) }
      const r = await shareFile(pdfRef.current.file)
      setReady(r === 'tap')
      if (r === 'downloaded') toast.success('تم تنزيل ملف الفاتورة PDF')
    } catch (e) {
      console.error('share failed', e)
      pdfRef.current = null
      toast.error('تعذّر تجهيز ملف الفاتورة — أعد تحميل الصفحة وحاول مجدداً')
    }
    setSharing(false)
  }

  return (
    <Modal open onClose={onClose} title={animate ? 'إتمام البيع' : `فاتورة ${data.invoice_no}`} size={a4 ? 'lg' : 'sm'}
      footer={<>
        <Button variant={ready ? 'success' : 'secondary'} loading={sharing} disabled={!done || sharing} onClick={() => void share()}><Share2 className="h-4 w-4" /> {ready ? 'الملف جاهز — اضغط للمشاركة' : 'مشاركة PDF'}</Button>
        <Button disabled={!done} onClick={() => (isNative() ? void share() : void printArea('print-area', a4 ? 'a4' : 'receipt'))}><Printer className="h-4 w-4" /> طباعة</Button>
      </>}>

      <StaffSummary data={data} />
      {animate && (
        <div className="relative z-10 mx-auto -mb-1 w-full max-w-[330px] rounded-t-2xl bg-gradient-to-b from-brand-800 to-brand-950 px-4 pb-3 pt-3 text-cream-100 shadow-lg">
          <div className="flex items-center justify-between text-xs">
            <span className="flex items-center gap-2 font-semibold">
              {done ? <CheckCircle2 className="pop-in h-4 w-4 text-emerald-400" /> : <Printer className="printer-shake h-4 w-4 text-gold-300" />}
              {done ? 'اكتملت العملية' : 'جارٍ طباعة الإيصال...'}
            </span>
            <span className="rounded-md bg-white/10 px-2 py-0.5 font-bold tabular-nums text-gold-200" dir="ltr">{fmtMoney(data.total)}</span>
          </div>
          <div className="mt-2.5 h-1.5 rounded-full bg-black/50 shadow-inner" />{/* فتحة خروج الورق */}
        </div>
      )}

      {canHide && <label className="mb-2 flex items-center gap-2 text-sm"><input type="checkbox" checked={noPrice} onChange={(e) => setNoPrice(e.target.checked)} /> فاتورة بدون أسعار (للتسويات)</label>}
      {a4 && <style>{`#print-area.a4{background:#fff url(/branding/letterhead-a4.webp) top center/100% auto no-repeat;aspect-ratio:210/297;padding:36% 8% 20%}
@media print{@page{size:A4;margin:0}#print-area.a4{width:210mm!important;max-width:none;height:297mm;padding:76mm 16mm 42mm;-webkit-print-color-adjust:exact;print-color-adjust:exact}}`}</style>}
      <div className={clsx('mx-auto overflow-hidden', a4 ? 'max-w-[560px]' : 'receipt-view', !a4 && animate && 'max-w-[330px]')}>
        <div id="print-area"
          className={clsx('mx-auto w-full bg-surface leading-5', animate && 'paper-out border-x border-b border-cream-300 pb-3 shadow-md', animate && done && '!animate-none',
            a4 ? 'a4 text-[12px]' : 'receipt80 max-w-[320px] px-3 text-[12.5px] font-medium text-[#2b1a0b]')}>
          <div className="text-center">
            {/* ترويسة متجهة (SVG) من نموذج الفاتورة — حادة بأي حجم طباعة أو تكبير */}
            {!a4 && <img src="/branding/receipt/header.svg" alt={company?.name ?? 'هاشم للطيب'} className="mx-auto mb-1 block w-full" decoding="sync" />}
          </div>
          <hr className="my-2 border-dashed" />
          <div>رقم الفاتورة: <b>{data.invoice_no}</b></div>
          <div>التاريخ: {fmtDateTime(data.invoice_date)}</div>
          {data.branch && <div>الفرع: {data.branch}</div>}
          {data.cashier && <div>البائع: {data.cashier}</div>}
          {data.customer && <div>العميل: {data.customer}</div>}
          <hr className="my-2 border-dashed" />
          <table className="w-full">
            <thead><tr className="border-b border-dashed"><th className="text-start">الصنف</th><th>كمية</th>{!noPrice && <th className="text-end">المبلغ</th>}</tr></thead>
            <tbody>
              {data.items.map((i, k) => (
                <tr key={k}>
                  <td className="py-0.5">{i.name}{!noPrice && <div className="text-[10px] text-stone-500">{fmtMoney(i.unit_price, false)}</div>}</td>
                  <td className="text-center">{qtyText(weights, i.product_id, i.qty)}</td>
                  {!noPrice && <td className="text-end">{fmtMoney(i.qty * i.unit_price, false)}</td>}
                </tr>
              ))}
            </tbody>
            <tfoot><tr className="border-t border-dashed font-bold"><td className="pt-1">إجمالي الكمية</td><td className="pt-1 text-center">{qtySum(weights, data.items)}</td>{!noPrice && <td />}</tr></tfoot>
          </table>
          <hr className="my-2 border-dashed" />
          {!noPrice && <>
          {/* فاتورة العميل لا تفصّل الضريبة: المجموع يشمل ما حُصّل منها، والمتبقي الآجل وحده يُكتب «مع الضريبة»، والتفصيل للموظف في StaffSummary */}
          <Row l="المجموع" v={fmtMoney(data.total + data.discount)} />
          {data.discount > 0 && <Row l="الخصم" v={`- ${fmtMoney(data.discount)}`} />}
          <div className="flex justify-between border-t border-dashed pt-1 text-sm font-bold"><span>الصافي</span><span>{fmtMoney(data.total)}</span></div>
          {!!data.returns_total && <>
            <Row l="المرتجعات" v={`- ${fmtMoney(data.returns_total)}`} />
            <div className="flex justify-between text-sm font-bold"><span>الصافي بعد المرتجعات</span><span>{fmtMoney(data.net_after_returns ?? 0)}</span></div>
          </>}
          {data.payments?.map((p, k) => <Row key={k} l={p.method} v={fmtMoney(p.amount)} />)}
          {!!data.refunded && <Row l="المُسترد للعميل" v={`- ${fmtMoney(data.refunded)}`} />}
          {data.change_amount > 0 && <Row l="الباقي للعميل" v={fmtMoney(data.change_amount)} />}
          {data.remaining > 0 && <Row l={data.credit_tax ? 'المتبقي (آجل) مع الضريبة' : 'المتبقي (آجل)'} v={fmtMoney(data.remaining + (data.credit_tax ?? 0))} />}
          </>}

          {data.note && <div className="mt-2 whitespace-pre-line break-words rounded border border-dashed border-stone-400 px-2 py-1.5"><b>ملاحظة الفاتورة:</b> {data.note}</div>}

          {company?.return_policy_text && (
            a4 ? (
              <>
                <hr className="my-2 border-dashed" />
                <div className="text-center font-bold">ملاحظة:</div>
                <div className="mt-1 whitespace-pre-line text-center text-[11px] leading-5">{company.return_policy_text}</div>
              </>
            ) : (
              <div className="mt-4 text-center">
                <img src="/branding/receipt/note-title.svg" alt="ملاحظة" className="mx-auto block h-7" decoding="sync" />
                <div className="mt-1 whitespace-pre-line text-[11.5px] font-bold leading-5 text-[#5b3a1a]">{company.return_policy_text}</div>
              </div>
            )
          )}
          {a4 && company?.invoice_footer && <div className="mt-3 text-center text-sm font-bold">{company.invoice_footer}</div>}

          {!a4 && (
            <>
              <img src="/branding/receipt/thanks.svg" alt={company?.invoice_footer ?? 'شكراً لاختياركم هاشم للطيب'} className="mx-auto mt-4 block w-[86%]" decoding="sync" />
              <img src="/branding/receipt/contacts.svg" alt="" className="mx-auto mt-3 block w-[94%]" decoding="sync" />
              <div className="mt-3 border-t-[1.5px] border-[#5b3a1a]" />
              <div className="mx-auto mt-2.5 w-[92%] rounded-xl border-[1.5px] border-[#5b3a1a] px-3 py-1.5">
                <svg ref={barcodeRef} className="block h-11 w-full" shapeRendering="crispEdges" />
              </div>
            </>
          )}

          {/* حافة إيصال مسنّنة */}
          <div className="no-print mt-3 h-2 w-full" style={{ background: 'linear-gradient(-45deg, transparent 4px, #fff 0) 0 0/8px 8px, linear-gradient(45deg, transparent 4px, #f1e6d6 0) 0 0/8px 8px' }} />
        </div>
      </div>
    </Modal>
  )
}

/** ملخص الموظف أعلى الفاتورة: المجموع قبل الضريبة وبعدها والمتبقي معها — على الشاشة فقط، خارج منطقة الطباعة وملف PDF */
function StaffSummary({ data }: { data: ReceiptData }) {
  const credit = data.credit_tax ?? 0
  if (!(data.tax_amount > 0 || credit > 0)) return null
  const rows: [string, number][] = [
    ...(data.returns_total ? [] : [['المجموع بدون الضريبة', data.total - data.tax_amount], ['المجموع مع الضريبة', data.total + credit]] as [string, number][]),
    ...(data.remaining > 0 ? [['المتبقي مع الضريبة', data.remaining + credit]] as [string, number][] : []),
  ]
  if (!rows.length) return null
  return (
    <div className="no-print mb-2 space-y-0.5 rounded-xl border border-amber-300 bg-amber-50 p-2.5 text-sm text-amber-900">
      {rows.map(([l, v]) => <div key={l} className="flex justify-between"><span>{l}</span><b>{fmtMoney(v)}</b></div>)}
      <div className="text-xs">للموظف فقط — لا تظهر في الطباعة</div>
    </div>
  )
}

const Row = ({ l, v }: { l: string; v: string }) => <div className="flex justify-between"><span>{l}</span><span>{v}</span></div>
