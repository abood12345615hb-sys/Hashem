import { useEffect, useRef, useState } from 'react'
import JsBarcode from 'jsbarcode'
import { Printer } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Field, Input } from '@/components/ui/Field'
import { fmtMoney } from '@/lib/formatters'

/**
 * طباعة باركود لكل منتج معروض حالياً في القائمة (كل العطور، أو تصنيف كامل بعد الفلترة)
 * بدل الاقتصار على منتج واحد كما في BarcodePrintDialog.
 */
export function BulkBarcodePrintDialog({ products, onClose }: { products: any[] | null; onClose: () => void }) {
  const [copies, setCopies] = useState(1)
  const items = (products ?? []).filter((p) => p.barcode)
  const refs = useRef<(SVGSVGElement | null)[]>([])
  const n = Math.max(1, Math.min(copies || 1, 10))

  useEffect(() => {
    refs.current.forEach((el, idx) => {
      const product = items[Math.floor(idx / n)]
      if (el && product?.barcode) {
        try { JsBarcode(el, product.barcode, { format: 'CODE128', height: 40, fontSize: 12, margin: 2, displayValue: true }) } catch { /* باركود غير صالح */ }
      }
    })
  }, [products, copies]) // eslint-disable-line

  if (!products) return null
  const skipped = products.length - items.length

  return (
    <Modal open onClose={onClose} title={`طباعة باركود الكل (${items.length} منتج)`}
      footer={<><Button variant="secondary" onClick={onClose}>إغلاق</Button><Button disabled={!items.length} onClick={() => window.print()}><Printer className="h-4 w-4" /> طباعة</Button></>}>
      <Field label="عدد النسخ لكل منتج" className="mb-2 max-w-[200px]">
        <Input type="number" min={1} max={10} value={copies} onChange={(e) => setCopies(Number(e.target.value))} />
      </Field>
      {skipped > 0 && <div className="mb-3 text-xs text-amber-600">تم تجاهل {skipped} منتج بلا باركود.</div>}
      {!items.length ? (
        <div className="py-6 text-center text-sm text-stone-400">لا توجد منتجات لها باركود ضمن القائمة الحالية.</div>
      ) : (
        <div id="print-area" className="grid grid-cols-2 gap-2">
          {items.flatMap((product, pi) => Array.from({ length: n }).map((_, ci) => (
            <div key={`${product.id}-${ci}`} className="rounded border border-dashed border-stone-300 p-1 text-center text-[10px]">
              <div className="truncate font-semibold">{product.name}</div>
              <svg ref={(el) => { refs.current[pi * n + ci] = el }} className="mx-auto" />
              <div>{fmtMoney(product.retail_price)}</div>
            </div>
          )))}
        </div>
      )}
    </Modal>
  )
}
