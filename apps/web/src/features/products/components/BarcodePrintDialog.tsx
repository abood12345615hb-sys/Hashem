import { useState } from 'react'
import { Printer } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Field, Input } from '@/components/ui/Field'
import { printArea } from '@/lib/printReceipt'
import { BarcodeLabels } from './BarcodeLabels'

export function BarcodePrintDialog({ product, onClose }: { product: any | null; onClose: () => void }) {
  const [copies, setCopies] = useState(1)

  if (!product) return null
  const n = Math.max(1, Math.min(copies || 1, 60))
  return (
    <Modal open onClose={onClose} title={`طباعة باركود: ${product.name}`}
      footer={<><Button variant="secondary" onClick={onClose}>إغلاق</Button><Button onClick={() => void printArea('print-area', 'labels')}><Printer className="h-4 w-4" /> طباعة</Button></>}>
      <Field label="عدد النسخ" className="mb-4 max-w-[160px]">
        <Input type="number" min={1} max={60} value={copies} onChange={(e) => setCopies(Number(e.target.value))} />
      </Field>
      <BarcodeLabels products={[product]} copies={n} />
    </Modal>
  )
}
