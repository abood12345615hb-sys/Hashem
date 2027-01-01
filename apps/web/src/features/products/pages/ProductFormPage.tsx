import { fromGrams, toGrams } from '@/hooks/useWeights'
import { fmtNum } from '@/lib/formatters'
import { useEffect, useState } from 'react'
import { useNavigate, useParams } from 'react-router-dom'
import { useForm } from 'react-hook-form'
import { z } from 'zod'
import { zodResolver } from '@hookform/resolvers/zod'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { PageHeader } from '@/components/shared/PageHeader'
import { Button } from '@/components/ui/Button'
import { Field, Input, Select } from '@/components/ui/Field'
import { DropZone } from '@/components/ui/DropZone'
import { HeaderSkeleton, Skeleton } from '@/components/ui/Skeleton'
import { fetchProductPrices, useCanViewCost, useCanViewWholesale } from '@/lib/costs'
import { prepareUpload } from '@/lib/compress'

const num = (label: string) => z.number({ error: `${label}: أدخل رقماً` }).min(0, `${label}: لا يقل عن صفر`)

const SIZES = ['50 ملي', '80 ملي', '100 ملي']
const schema = z.object({
  name: z.string().min(2, 'اسم المنتج مطلوب'),
  sku: z.string().optional(),
  barcode: z.string().optional(),
  category_id: z.string().min(1, 'اختر التصنيف'),
  unit_id: z.string().min(1, 'اختر الوحدة'),
  size_label: z.string().optional(),
  cost_price: num('سعر الشراء'),
  wholesale_price: num('سعر الجملة'),
  retail_price: num('سعر البيع').optional(), // اختياري: بلا سعر = 0 في الفاتورة
  min_stock: num('الحد الأدنى'),
  tax_rate_id: z.string().optional(),
  is_active: z.boolean(),
  track_expiry: z.boolean(),
})
type Form = z.infer<typeof schema>

export default function ProductFormPage() {
  const { id } = useParams()
  const editing = !!id
  const nav = useNavigate()
  const qc = useQueryClient()
  const [imageUrl, setImageUrl] = useState<string | null>(null)
  const [uploading, setUploading] = useState(false)

  const { register, handleSubmit, reset, watch, setValue, formState: { errors, isSubmitting } } = useForm<Form>({
    resolver: zodResolver(schema),
    defaultValues: { is_active: true, track_expiry: false, cost_price: 0, wholesale_price: 0, min_stock: 0 },
  })

  const lookups = useQuery({
    queryKey: ['product-form-lookups'],
    queryFn: async () => {
      const [c, u, t] = await Promise.all([
        supabase.from('categories').select('id,name').eq('is_active', true).order('sort_order'),
        supabase.from('units').select('id,name,grams').eq('is_active', true).order('name'),
        supabase.from('tax_rates').select('id,name,rate').eq('is_active', true).order('name'),
      ])
      return { cats: c.data ?? [], units: u.data ?? [], taxes: t.data ?? [] }
    },
  })

  const canCost = useCanViewCost()
  const canWholesale = useCanViewWholesale()
  const { data: product, isLoading } = useQuery({
    queryKey: ['product', id, canCost, canWholesale], enabled: editing,
    queryFn: async () => {
      const { data, error } = await supabase.from('products').select('id,sku,barcode,name,category_id,unit_id,size_label,image_url,retail_price,min_stock,tax_rate_id,is_active,created_at,updated_at,track_expiry').eq('id', id!).single()
      if (error) throw error
      const pr = canCost || canWholesale ? (await fetchProductPrices([id!]))[id!] : undefined
      return { ...data, cost_price: pr?.cost_price ?? 0, wholesale_price: pr?.wholesale_price ?? 0 }
    },
  })

  useEffect(() => {
    if (product) {
      reset({ ...product, barcode: product.barcode ?? '', size_label: product.size_label ?? '', tax_rate_id: product.tax_rate_id ?? '',
        cost_price: Number(product.cost_price), wholesale_price: Number(product.wholesale_price),
        retail_price: Number(product.retail_price) || undefined, min_stock: Number(product.min_stock), track_expiry: !!product.track_expiry })
      setImageUrl(product.image_url)
    }
  }, [product, reset])

  const uploadImage = async (file: File) => {
    setUploading(true)
    const pre = await prepareUpload(file, { maxDim: 900, targetKB: 80 })
    const path = `${crypto.randomUUID()}.${pre.ext}`
    const { error } = await supabase.storage.from('product-images').upload(path, pre.blob, { contentType: pre.contentType, cacheControl: '31536000' })
    setUploading(false)
    if (error) return toast.error(errMsg(error))
    setImageUrl(supabase.storage.from('product-images').getPublicUrl(path).data.publicUrl)
  }

  const sizeNow = watch('size_label')
  const unitNow = lookups.data?.units.find((u: any) => u.id === watch('unit_id')) as { name: string; grams: number | null } | undefined
  const grams = Number(unitNow?.grams ?? 0)
  const [retailNow, costNow, wholesaleNow] = watch(['retail_price', 'cost_price', 'wholesale_price'])
  const minNow = watch('min_stock')
  const onSubmit = async (v: Form) => {
    const payload: Record<string, unknown> = {
      ...v, retail_price: v.retail_price ?? 0, size_label: v.size_label || null, tax_rate_id: v.tax_rate_id || null, image_url: imageUrl,
    }
    // الرمز والباركود يولّدهما الخادم تلقائياً (فريدان لكل منتج) ولا يُعدَّلان من النموذج
    delete payload.sku
    delete payload.barcode
    // بدون الصلاحية: لا نرسل سعر الشراء/الجملة (لا نمسحهما بصفر)
    if (!canCost) delete payload.cost_price
    if (!canWholesale) delete payload.wholesale_price
    const { error } = editing
      ? await supabase.from('products').update(payload).eq('id', id!)
      : await supabase.from('products').insert(payload)
    if (error) return toast.error(errMsg(error))
    toast.success('تم حفظ المنتج')
    qc.invalidateQueries({ queryKey: ['products'] })
    nav('/products')
  }

  if (editing && isLoading) return <><HeaderSkeleton actions={1} /><div className="grid gap-5 lg:grid-cols-3"><div className="card space-y-4 p-5 lg:col-span-2">{Array.from({ length: 6 }).map((_, i) => <div key={i} className="space-y-2"><Skeleton className="h-3 w-24" /><Skeleton className="h-11 w-full !rounded-xl" /></div>)}</div><div className="card p-5"><Skeleton className="h-48 w-full !rounded-2xl" /></div></div></>
  const L = lookups.data

  return (
    <>
      <PageHeader title={editing ? 'تعديل منتج' : 'إضافة منتج'} />
      <form onSubmit={handleSubmit(onSubmit)} className="card grid gap-5 p-5 lg:grid-cols-[260px_1fr]">
        <div>
          <div className="mb-2 text-xs font-semibold text-brand-600">صورة المنتج</div>
          <DropZone accept="image/*" label={uploading ? 'جارٍ الرفع...' : 'اسحب صورة المنتج هنا'} hint="PNG أو JPG حتى 10 MB" previewUrl={imageUrl}
            onChange={(f) => f && uploadImage(f)} disabled={uploading} />
        </div>

        <div className="grid gap-4 sm:grid-cols-2">
          <Field label="اسم المنتج *" error={errors.name?.message} className="sm:col-span-2"><Input {...register('name')} /></Field>
          <Field label="التصنيف *" error={errors.category_id?.message}>
            <Select {...register('category_id')}><option value="">— اختر —</option>{L?.cats.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</Select>
          </Field>
          <Field label="رمز المنتج" hint={editing ? undefined : 'يُولَّد تلقائياً عند الحفظ'}>
            <Input dir="ltr" readOnly disabled placeholder="يُولَّد تلقائياً" {...register('sku')} /></Field>
          <Field label="الباركود" hint={editing ? 'باركود EAN-13 فريد لهذا المنتج' : 'يُولَّد باركود جديد تلقائياً عند الحفظ'}>
            <Input dir="ltr" readOnly disabled placeholder="يُولَّد تلقائياً" {...register('barcode')} /></Field>
          <Field label="الوحدة *" error={errors.unit_id?.message} hint={grams > 1 ? `1 ${unitNow!.name.trim()} = ${fmtNum(grams)} جرام — الكمية تُكتب وتُعرض بالجرام في كل الشاشات، والأسعار لكل ${unitNow!.name.trim()}` : undefined}>
            <Select {...register('unit_id')}><option value="">— اختر —</option>{L?.units.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</Select>
          </Field>
          <Field label="الحجم">
            <Select {...register('size_label')}>
              <option value="">— اختر الحجم —</option>
              {SIZES.map((z) => <option key={z} value={z}>{z}</option>)}
              {editing && sizeNow && !SIZES.includes(sizeNow) && <option value={sizeNow}>{sizeNow} (قديم)</option>}
            </Select></Field>
          <Field label="الضريبة">
            <Select {...register('tax_rate_id')}><option value="">افتراضي (5%)</option>{L?.taxes.map((t) => <option key={t.id} value={t.id}>{t.name} ({t.rate}%)</option>)}</Select>
          </Field>
          {canCost && <Field label="سعر الشراء (التكلفة)" error={errors.cost_price?.message}><Input type="number" step="any" {...register('cost_price', { valueAsNumber: true })} /></Field>}
          {canWholesale && <Field label="سعر الجملة" error={errors.wholesale_price?.message}><Input type="number" step="any" {...register('wholesale_price', { valueAsNumber: true })} /></Field>}
          <div className="sm:col-span-2">
            <Field label="سعر البيع (اختياري)" error={errors.retail_price?.message}>
              <Input type="number" step="any" placeholder="بدون سعر بيع" {...register('retail_price', { setValueAs: (x) => (x === '' || x == null ? undefined : Number(x)) })} /></Field>
            <div className="mt-2 flex flex-wrap gap-2">
              {canCost && <Button size="sm" variant="secondary" disabled={!(costNow > 0)} onClick={() => setValue('retail_price', costNow, { shouldValidate: true })}>بسعر التكلفة</Button>}
              {canWholesale && <Button size="sm" variant="secondary" disabled={!(wholesaleNow > 0)} onClick={() => setValue('retail_price', wholesaleNow, { shouldValidate: true })}>بسعر الجملة</Button>}
              <Button size="sm" variant="secondary" disabled={!retailNow} onClick={() => setValue('retail_price', undefined, { shouldValidate: true })}>بدون سعر بيع</Button>
            </div>
            {!retailNow && <p className="mt-2 rounded-lg bg-amber-50 p-2 text-xs text-amber-800">بلا سعر بيع: يظهر المنتج في الفاتورة بسعر 0 ويُباع مجاناً، وتُخصم كميته من المخزون.</p>}
          </div>
          <Field label={grams ? 'الحد الأدنى للمخزون (جرام)' : 'الحد الأدنى للمخزون'} error={errors.min_stock?.message}>
            {grams ? <Input type="number" min={0} step={1} value={Number.isFinite(minNow) ? toGrams(minNow, grams) : ''} onChange={(e) => setValue('min_stock', fromGrams(Number(e.target.value), grams), { shouldValidate: true })} />
              : <Input type="number" step="any" {...register('min_stock', { valueAsNumber: true })} />}</Field>
          <label className="flex items-center gap-2 text-sm sm:col-span-2"><input type="checkbox" className="h-5 w-5 accent-brand-700" {...register('is_active')} /> المنتج نشط</label>
          <label className="flex items-center gap-2 text-sm sm:col-span-2"><input type="checkbox" className="h-5 w-5 accent-brand-700" {...register('track_expiry')} /> يتطلب تاريخ انتهاء عند الشراء (تتبع الدفعات والصرف بالأقرب انتهاءً)</label>
          <div className="flex justify-end gap-2 sm:col-span-2">
            <Button variant="secondary" onClick={() => nav('/products')}>إلغاء</Button>
            <Button type="submit" loading={isSubmitting}>حفظ</Button>
          </div>
        </div>
      </form>
    </>
  )
}
