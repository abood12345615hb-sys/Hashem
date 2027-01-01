import { QtyInput } from '@/components/shared/Qty'
import { useWeights } from '@/hooks/useWeights'
import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useQueryClient } from '@tanstack/react-query'
import { Trash2 } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { useAuth } from '@/store/auth.store'
import { usePermission } from '@/hooks/usePermission'
import { PageHeader } from '@/components/shared/PageHeader'
import { ProductPicker, type PickedProduct } from '@/components/shared/ProductPicker'
import { BranchSelect } from '@/components/shared/BranchSelect'
import { Button } from '@/components/ui/Button'
import { Field, Input, Textarea } from '@/components/ui/Field'

/** qty: لمنتجات الوزن فقط. بقية المنتجات تُطلب بالاسم، والكمية يحددها مدير المخزن عند الاعتماد */
interface Line { product: PickedProduct; qty: number | null; note: string }

export default function RequestFormPage() {
  const nav = useNavigate()
  const qc = useQueryClient()
  const myBranch = useAuth((s) => s.profile?.branch_id) ?? ''
  const { seesAllBranches } = usePermission()
  const [branchId, setBranchId] = useState(myBranch)
  const [lines, setLines] = useState<Line[]>([])
  const [note, setNote] = useState('')
  const [saving, setSaving] = useState(false)
  const weights = useWeights()

  const add = (p: PickedProduct) => {
    if (lines.some((l) => l.product.id === p.id)) return toast.info('المنتج مضاف مسبقاً')
    setLines([...lines, { product: p, qty: weights[p.id] ? 1 : null, note: '' }])
  }
  const upd = (i: number, patch: Partial<Line>) => setLines(lines.map((l, k) => (k === i ? { ...l, ...patch } : l)))

  const submit = async () => {
    if (!branchId) return toast.error('اختر الفرع')
    if (!lines.length) return toast.error('أضف منتجاً واحداً على الأقل')
    setSaving(true)
    const { data: req, error } = await supabase.rpc('fn_create_stock_request', {
      p: { branch_id: branchId, note: note || null, items: lines.map((l) => ({ product_id: l.product.id, qty: l.qty || null, note: l.note || null })) },
    })
    if (error || !req) { setSaving(false); return toast.error(errMsg(error)) }
    setSaving(false)
    toast.success('تم إرسال الطلب')
    qc.invalidateQueries({ queryKey: ['requests'] })
    nav(`/requests/${(req as any).id}`)
  }

  return (
    <>
      <PageHeader title="طلب بضاعة جديد" subtitle="اختر المنتجات بالاسم فقط — الكمية يحددها مدير المخزن" />
      <div className="card space-y-4 p-5">
        {seesAllBranches && <Field label="الفرع الطالب" className="max-w-xs"><BranchSelect onlyBranches value={branchId} onChange={setBranchId} /></Field>}
        <Field label="إضافة منتج"><ProductPicker onPick={add} priceField="wholesale_price" /></Field>

        <div className="divide-y divide-cream-200 rounded-lg border border-cream-300">
          {!lines.length && <div className="p-8 text-center text-sm text-stone-400">لم تُضف منتجات بعد</div>}
          {lines.map((l, i) => (
            <div key={l.product.id} className="flex flex-wrap items-center gap-2 p-3">
              <div className="min-w-[9rem] flex-1 text-sm font-semibold">{l.product.name}</div>
              {weights[l.product.id] && <div className="w-32"><QtyInput id={l.product.id} placeholder="الوزن" value={l.qty || ''} onValue={(qty) => upd(i, { qty })} /></div>}
              <button aria-label="حذف" onClick={() => setLines(lines.filter((_, k) => k !== i))} className="p-2 text-red-500 sm:order-last"><Trash2 className="h-4 w-4" /></button>
              <div className="w-full sm:w-64"><Input placeholder="ملاحظة (اختياري)" value={l.note} onChange={(e) => upd(i, { note: e.target.value })} /></div>
            </div>
          ))}
        </div>

        <Field label="ملاحظات الطلب"><Textarea value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        <div className="flex justify-end gap-2">
          <Button variant="secondary" onClick={() => nav('/requests')}>إلغاء</Button>
          <Button loading={saving} onClick={submit}>إرسال الطلب</Button>
        </div>
      </div>
    </>
  )
}
