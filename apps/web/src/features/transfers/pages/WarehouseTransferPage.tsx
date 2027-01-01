import { QtyInput } from '@/components/shared/Qty'
import { qtySum, useWeights } from '@/hooks/useWeights'
import { useMemo, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useQuery } from '@tanstack/react-query'
import { ArrowLeftRight, Barcode, Minus, Plus, Trash2 } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { useBranches } from '@/hooks/useLookups'
import { PageHeader } from '@/components/shared/PageHeader'
import { ScanButton } from '@/components/shared/ScanButton'
import { Button } from '@/components/ui/Button'
import { Field, Input, Select } from '@/components/ui/Field'

type Line = { product_id: string; name: string; barcode: string | null; qty: number }

/** تحويل مخزني مباشر بين أي فرعين (لمدير المخازن): ينشئ تحويلاً ثم يُصرف ويستلمه الفرع المستلم بعد المطابقة */
export default function WarehouseTransferPage() {
  const weights = useWeights()
  const nav = useNavigate()
  const { data: branches } = useBranches()
  const [from, setFrom] = useState('')
  const [to, setTo] = useState('')
  const [note, setNote] = useState('')
  const [scan, setScan] = useState('')
  const [lines, setLines] = useState<Line[]>([])
  const [busy, setBusy] = useState(false)

  const { data: products } = useQuery({
    queryKey: ['products', 'transfer-lookup'],
    queryFn: async () => {
      const { data, error } = await supabase.from('products').select('id,name,barcode,sku').eq('is_active', true).order('name').limit(5000)
      if (error) throw error
      return data ?? []
    },
    staleTime: 5 * 60_000,
  })
  const [pick, setPick] = useState('')
  const active = useMemo(() => (branches ?? []).filter((b: any) => b.is_active), [branches])

  const add = (p: { id: string; name: string; barcode: string | null }) => {
    setLines((ls) => {
      const i = ls.findIndex((l) => l.product_id === p.id)
      if (i >= 0) return ls.map((l, k) => (k === i ? { ...l, qty: l.qty + 1 } : l))
      return [...ls, { product_id: p.id, name: p.name, barcode: p.barcode, qty: 1 }]
    })
  }
  const onScan = (raw: string) => {
    const code = raw.trim()
    if (!code) return
    const p = products?.find((x: any) => x.barcode === code || x.sku === code)
    if (!p) return toast.error('لا يوجد منتج بهذا الباركود')
    add(p); setScan('')
  }

  const submit = async () => {
    if (!from || !to) return toast.error('اختر الفرع المحوِّل والفرع المستلم')
    if (from === to) return toast.error('لا يمكن التحويل إلى نفس الفرع')
    if (!lines.length || lines.some((l) => !(l.qty > 0))) return toast.error('أضف منتجاً واحداً على الأقل بكمية صحيحة')
    setBusy(true)
    const { data, error } = await supabase.rpc('fn_create_transfer', {
      p: { from_branch_id: from, to_branch_id: to, note: note || null, items: lines.map((l) => ({ product_id: l.product_id, qty: l.qty })) },
    })
    setBusy(false)
    if (error) return toast.error(errMsg(error))
    toast.success(`تم إنشاء التحويل ${data.transfer_no} — اصرفه ثم يستلمه الفرع المستلم`)
    nav(`/transfers/${data.id}`)
  }

  return (
    <>
      <PageHeader title="تحويل مخزني" subtitle="تحويل بضاعة من فرع إلى فرع (أو بوث)" />
      <div className="card space-y-4 p-5">
        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="من فرع *"><Select value={from} onChange={(e) => setFrom(e.target.value)}><option value="">— اختر —</option>{active.map((b: any) => <option key={b.id} value={b.id}>{b.name}</option>)}</Select></Field>
          <Field label="إلى فرع *"><Select value={to} onChange={(e) => setTo(e.target.value)}><option value="">— اختر —</option>{active.filter((b: any) => b.id !== from).map((b: any) => <option key={b.id} value={b.id}>{b.name}</option>)}</Select></Field>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Barcode className="h-5 w-5 text-brand-500" />
          <Input dir="ltr" placeholder="امسح الباركود ثم Enter" className="min-w-0 flex-1" value={scan} onChange={(e) => setScan(e.target.value)}
            onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); onScan(scan) } }} />
          <ScanButton title="مسح باركود المنتج" onScan={onScan} />
        </div>
        <Select value={pick} onChange={(e) => { const p = products?.find((x: any) => x.id === e.target.value); if (p) add(p); setPick('') }}>
          <option value="">+ أو اختر منتجاً من القائمة</option>
          {products?.map((p: any) => <option key={p.id} value={p.id}>{p.name}</option>)}
        </Select>

        <div className="divide-y divide-cream-200 rounded-xl border border-cream-300">
          {lines.length === 0 && <div className="p-6 text-center text-sm text-brand-300">لم تُضف أصناف بعد</div>}
          {lines.map((l) => (
            <div key={l.product_id} className="flex items-center gap-2 p-3">
              <div className="min-w-0 flex-1"><div className="truncate font-semibold">{l.name}</div><div dir="ltr" className="text-start text-[11px] text-stone-400">{l.barcode}</div></div>
              <button type="button" className="p-2" onClick={() => setLines((ls) => ls.map((x) => (x.product_id === l.product_id ? { ...x, qty: x.qty > 1 ? x.qty - 1 : x.qty } : x)))}><Minus className="h-4 w-4" /></button>
              <QtyInput id={l.product_id} className="!w-20 text-center" value={l.qty} onValue={(qty) => setLines((ls) => ls.map((x) => (x.product_id === l.product_id ? { ...x, qty } : x)))} />
              <button type="button" className="p-2" onClick={() => setLines((ls) => ls.map((x) => (x.product_id === l.product_id ? { ...x, qty: x.qty + 1 } : x)))}><Plus className="h-4 w-4" /></button>
              <button type="button" className="p-2 text-red-500" onClick={() => setLines((ls) => ls.filter((x) => x.product_id !== l.product_id))}><Trash2 className="h-4 w-4" /></button>
            </div>
          ))}
        </div>
        <Field label="ملاحظة"><Input value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        <div className="flex items-center justify-between">
          <span className="text-sm text-brand-500">إجمالي الكمية: {qtySum(weights, lines)}</span>
          <Button loading={busy} onClick={submit}><ArrowLeftRight className="h-4 w-4" /> إنشاء التحويل</Button>
        </div>
      </div>
    </>
  )
}
