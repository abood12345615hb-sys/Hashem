import { useState } from 'react'
import { Printer } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Field, Input } from '@/components/ui/Field'
import { printArea } from '@/lib/printReceipt'
import { BarcodeLabels } from './BarcodeLabels'

/**
 * طباعة باركود لكل منتج معروض حالياً في القائمة (كل العطور، أو تصنيف كامل بعد الفلترة)
 * بدل الاقتصار على منتج واحد كما في BarcodePrintDialog.
 */
export function BulkBarcodePrintDialog({ products, onClose }: { products: any[] | null; onClose: () => void }) {
  const [copies, setCopies] = useState(1)
  const items = (products ?? []).filter((p) => p.barcode)
  const n = Math.max(1, Math.min(copies || 1, 10))

  if (!products) return null
  const skipped = products.length - items.length

  return (
    <Modal open onClose={onClose} title={`طباعة باركود الكل (${items.length} منتج)`}
      footer={<><Button variant="secondary" onClick={onClose}>إغلاق</Button><Button disabled={!items.length} onClick={() => void printArea('print-area', 'labels')}><Printer className="h-4 w-4" /> طباعة</Button></>}>
      <Field label="عدد النسخ لكل منتج" className="mb-2 max-w-[200px]">
        <Input type="number" min={1} max={10} value={copies} onChange={(e) => setCopies(Number(e.target.value))} />
      </Field>
      {skipped > 0 && <div className="mb-3 text-xs text-amber-600">تم تجاهل {skipped} منتج بلا باركود.</div>}
      {!items.length ? (
        <div className="py-6 text-center text-sm text-stone-400">لا توجد منتجات لها باركود ضمن القائمة الحالية.</div>
      ) : (
        <BarcodeLabels products={items} copies={n} />
      )}
    </Modal>
  )
}
