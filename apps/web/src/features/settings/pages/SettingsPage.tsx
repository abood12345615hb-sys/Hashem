import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { BellRing, Building2, Calculator, Clock, Coins, Database, FileText, Printer, Ruler, Save, ShieldCheck, Tags, Warehouse } from 'lucide-react'
import clsx from 'clsx'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { usePermission } from '@/hooks/usePermission'
import { useAuth } from '@/store/auth.store'
import { saveBrandingCache, saveSetting, useBranches, useCompany, useSetting } from '@/hooks/useLookups'
import { PageHeader } from '@/components/shared/PageHeader'
import { Button } from '@/components/ui/Button'
import { Field, Input, Select, Textarea } from '@/components/ui/Field'
import { PaymentMethodsPage, TaxesPage, UnitsPage } from '@/features/lookups/pages/LookupPages'
import { DropZone } from '@/components/ui/DropZone'
import { FormCardSkeleton } from '@/components/ui/Skeleton'
import { BackupTab } from '../components/BackupTab'
import { BroadcastTab } from '../components/BroadcastTab'
import type { PosTaxSetting } from '@/hooks/useTaxMode'
import { usePosDiscountSetting, type PosDiscountMode } from '@/hooks/usePosDiscount'
import { IDLE_KEY, type IdleSetting } from '@/components/shared/IdleLogout'
import { prepareUpload } from '@/lib/compress'

const TABS = [
  { k: 'company', l: 'بيانات الشركة', i: Building2 }, { k: 'invoice', l: 'الفواتير والطباعة', i: Printer }, { k: 'commission', l: 'العمولات', i: Calculator }, { k: 'hours', l: 'الدوام الرسمي', i: Clock },
  { k: 'inventory', l: 'المخزون والبيع', i: Warehouse }, { k: 'taxes', l: 'الضرائب', i: FileText }, { k: 'payments', l: 'طرق الدفع', i: Coins },
  { k: 'units', l: 'الوحدات', i: Ruler }, { k: 'categories', l: 'التصنيفات', i: Tags }, { k: 'backup', l: 'النسخ الاحتياطي', i: Database }, { k: 'security', l: 'الأمان والخمول', i: ShieldCheck },
  // لمدير النظام فقط
  { k: 'broadcast', l: 'إرسال الإشعارات', i: BellRing },
] as const

export default function SettingsPage() {
  const { can } = usePermission()
  const [tab, setTab] = useState<(typeof TABS)[number]['k']>('company')
  const canEdit = can('settings', 'update')
  const isSuper = useAuth((s) => s.profile?.role.code === 'super_admin')
  const tabs = TABS.filter((t) => t.k !== 'broadcast' || isSuper)

  return (
    <>
      <PageHeader title="إعدادات النظام" />
      <div className="grid gap-5 lg:grid-cols-[230px_1fr]">
        <nav className="card flex gap-1 overflow-x-auto p-2 lg:flex-col">
          {tabs.map((t) => (
            <button key={t.k} onClick={() => setTab(t.k)}
              className={clsx('flex items-center gap-2.5 whitespace-nowrap rounded-xl px-3 py-2.5 text-sm font-semibold transition', tab === t.k ? 'bg-brand-800 text-gold-200' : 'text-brand-500 hover:bg-cream-100')}>
              <t.i className="h-4 w-4" /> {t.l}
            </button>
          ))}
        </nav>
        <div className="min-w-0">
          {tab === 'company' && <CompanyTab canEdit={canEdit} />}
          {tab === 'invoice' && <InvoiceTab canEdit={canEdit} />}
          {tab === 'commission' && <CommissionTab canEdit={canEdit} />}
          {tab === 'hours' && <WorkHoursTab canEdit={canEdit} />}
          {tab === 'inventory' && <InventoryTab canEdit={canEdit} />}
          {tab === 'taxes' && <div className="space-y-5"><PosTaxCard /><TaxModeCard /><TaxesPage /></div>}
          {tab === 'payments' && <PaymentMethodsPage />}
          {tab === 'units' && <UnitsPage />}
          {tab === 'categories' && <div className="card p-8 text-center"><p className="mb-4 text-brand-500">تُدار التصنيفات من صفحتها المستقلة.</p><Link to="/categories" className="btn bg-brand-700 text-cream-50">فتح التصنيفات</Link></div>}
          {tab === 'backup' && <BackupTab />}
          {tab === 'security' && <IdleLogoutCard />}
          {tab === 'broadcast' && isSuper && <BroadcastTab />}
        </div>
      </div>
    </>
  )
}

function CompanyTab({ canEdit }: { canEdit: boolean }) {
  const qc = useQueryClient()
  const { data, isLoading } = useCompany()
  const [f, setF] = useState<any>({ name: '', phone: '', mobile: '', invoice_footer: '', logo_url: '', return_policy_text: '' })
  const [busy, setBusy] = useState(false)
  useEffect(() => { if (data) setF({ ...f, ...data }) }, [data]) // eslint-disable-line

  /** يحفظ الشعار في جدول company_profile فوراً (لا ينتظر زر «حفظ») ليظهر في كل أجزاء النظام وشاشة الدخول وعلى كل الأجهزة */
  const persistLogo = async (url: string | null) => {
    const res = data?.id
      ? await supabase.from('company_profile').update({ logo_url: url }).eq('id', data.id).select('id')
      : await supabase.from('company_profile').insert({ name: f.name || 'هاشم للطيب والعطور', logo_url: url }).select('id')
    if (res.error || !res.data?.length) { toast.error(errMsg(res.error ?? new Error('FORBIDDEN'))); return false }
    setF((s: any) => ({ ...s, logo_url: url ?? '' }))
    saveBrandingCache({ name: f.name || data?.name, logo_url: url })
    ;['company', 'branding'].forEach((k) => qc.invalidateQueries({ queryKey: [k] }))
    return true
  }
  const upload = async (file: File) => {
    const pre = await prepareUpload(file, { maxDim: 600, targetKB: 60 })
    const path = `logo/${crypto.randomUUID()}.${pre.ext}`
    const { error } = await supabase.storage.from('product-images').upload(path, pre.blob, { contentType: pre.contentType, cacheControl: '31536000' })
    if (error) return toast.error(errMsg(error))
    if (await persistLogo(supabase.storage.from('product-images').getPublicUrl(path).data.publicUrl)) toast.success('تم حفظ الشعار وتطبيقه في كل أجزاء النظام وشاشة الدخول')
  }
  const removeLogo = async () => { if (await persistLogo(null)) toast.success('تمت إزالة الشعار') }
  const save = async () => {
    setBusy(true)
    const payload = {
      name: f.name, phone: f.phone || null, mobile: f.mobile || null, logo_url: f.logo_url || null,
      invoice_footer: f.invoice_footer || null, return_policy_text: f.return_policy_text || null,
    }
    const res = data?.id ? await supabase.from('company_profile').update(payload).eq('id', data.id).select('id') : await supabase.from('company_profile').insert(payload).select('id')
    setBusy(false)
    if (res.error || !res.data?.length) return toast.error(errMsg(res.error ?? new Error('FORBIDDEN')))
    toast.success('تم الحفظ'); saveBrandingCache({ name: f.name, logo_url: f.logo_url || null }); qc.invalidateQueries({ queryKey: ['company'] }); qc.invalidateQueries({ queryKey: ['branding'] })
  }
  if (isLoading) return <FormCardSkeleton fields={6} />
  return (
    <div className="card space-y-5 p-6">
      <h3 className="font-bold text-brand-800">بيانات الشركة</h3>
      {canEdit
        ? <div className="space-y-2">
            <DropZone accept="image/*" label="شعار الشركة" hint="يُحفظ فور الرفع ويظهر في القائمة الجانبية وشاشة الدخول والسندات والتقارير. فاتورة البيع بترويسة التصميم الثابتة" previewUrl={f.logo_url} onChange={(file) => file && upload(file)} compact />
            {f.logo_url && <Button variant="ghost" size="sm" onClick={removeLogo}>إزالة الشعار</Button>}
          </div>
        : (f.logo_url && <img src={f.logo_url} className="h-20 rounded-2xl border border-cream-300 bg-surface object-contain p-2" alt="" />)}
      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="اسم الشركة (التجاري)" hint="يظهر في النظام والتقارير، واسم المستلم عند الدفع بالتحويل" className="sm:col-span-2"><Input disabled={!canEdit} value={f.name ?? ''} onChange={(e) => setF({ ...f, name: e.target.value })} /></Field>
        <Field label="الجوال" hint="يظهر للكاشير كرقم المستلم عند الدفع بالتحويل"><Input disabled={!canEdit} dir="ltr" value={f.mobile ?? ''} onChange={(e) => setF({ ...f, mobile: e.target.value })} /></Field>
        <Field label="هاتف بديل" hint="يُستخدم للتحويل إن كان الجوال فارغاً"><Input disabled={!canEdit} dir="ltr" value={f.phone ?? ''} onChange={(e) => setF({ ...f, phone: e.target.value })} /></Field>
        <Field label="سياسة الاستبدال" hint="تُطبع أسفل الفاتورة إن كُتبت" className="sm:col-span-2"><Textarea disabled={!canEdit} value={f.return_policy_text ?? ''} onChange={(e) => setF({ ...f, return_policy_text: e.target.value })} /></Field>
        <Field label="نص أسفل فاتورة A4" hint="الفاتورة الحرارية 80 مم تحمل عبارة الشكر المرسومة في تصميمها" className="sm:col-span-2"><Textarea disabled={!canEdit} value={f.invoice_footer ?? ''} onChange={(e) => setF({ ...f, invoice_footer: e.target.value })} /></Field>
      </div>
      <div className="rounded-xl bg-cream-100 p-3 text-xs text-brand-500">تصميم الفاتورة ثابت: الشعار والاسم الرسمي والسجل التجاري والهواتف وحسابات التواصل مرسومة فيه ولا تتغير من هذه الشاشة.</div>
      {canEdit && <Button loading={busy} onClick={save}><Save className="h-4 w-4" /> حفظ</Button>}
    </div>
  )
}

function SettingCard({ title, children, onSave, canEdit, busy, loading }: { title: string; children: React.ReactNode; onSave: () => void; canEdit: boolean; busy: boolean; loading?: boolean }) {
  if (loading) return <FormCardSkeleton fields={3} />
  return (<div className="card space-y-5 p-6"><h3 className="font-bold text-brand-800">{title}</h3>{children}{canEdit && <Button flash loading={busy} onClick={onSave}><Save className="h-4 w-4" /> حفظ</Button>}</div>)
}

function useSettingForm<T extends object>(key: string, fallback: T) {
  const qc = useQueryClient()
  const { data, isLoading: loading } = useSetting<T>(key, fallback)
  const [v, setV] = useState<T>(fallback)
  const [busy, setBusy] = useState(false)
  useEffect(() => { if (data) setV({ ...fallback, ...data }) }, [data]) // eslint-disable-line
  const save = async () => {
    setBusy(true)
    try { await saveSetting(key, v); toast.success('تم الحفظ'); qc.invalidateQueries({ queryKey: ['setting', key] }) } catch (e) { toast.error(errMsg(e)) }
    setBusy(false)
  }
  return { v, setV, save, busy, loading }
}

function InvoiceTab({ canEdit }: { canEdit: boolean }) {
  const { v, setV, save, busy, loading } = useSettingForm<{ paper: string }>('invoice.print', { paper: '80mm' })
  return (
    <SettingCard title="الفواتير والطباعة" canEdit={canEdit} busy={busy} loading={loading} onSave={save}>
      <Field label="حجم ورق الفاتورة" hint="الحراري 80mm للكاشير، أو A4 للفواتير الرسمية">
        <Select disabled={!canEdit} value={v.paper} onChange={(e) => setV({ ...v, paper: e.target.value })}><option value="80mm">حراري 80 مم</option><option value="A4">A4</option></Select>
      </Field>
      <p className="text-xs text-brand-300">نص أسفل الفاتورة والشعار من تبويب «بيانات الشركة». الطباعة من شاشة الفاتورة عبر طابعة النظام أو «حفظ كـ PDF».</p>
    </SettingCard>
  )
}

function CommissionTab({ canEdit }: { canEdit: boolean }) {
  const { v, setV, save, busy, loading } = useSettingForm<{ basis: string; type: string }>('commission.mode', { basis: 'net_sales', type: 'flat' })
  return (
    <SettingCard title="طريقة احتساب العمولة" canEdit={canEdit} busy={busy} loading={loading} onSave={save}>
      <Field label="أساس الاحتساب">
        <Select disabled={!canEdit} value={v.basis} onChange={(e) => setV({ ...v, basis: e.target.value })}>
          <option value="net_sales">صافي المبيعات (بعد الخصم والمرتجعات، بدون الضريبة)</option><option value="total">إجمالي الفواتير شاملاً الضريبة (بعد المرتجعات)</option></Select>
      </Field>
      <p className="text-xs text-brand-300">نسبة العمولة تُحدَّد لكل موظف من صفحة الموظفين، وتُحتسب شهرياً من صفحة العمولات أو عند حساب الرواتب.</p>
    </SettingCard>
  )
}

/** بداية الدوام وساعاته: يُحسب منها التأخير والوقت الإضافي عند تسجيل الحضور والانصراف */
function WorkHoursTab({ canEdit }: { canEdit: boolean }) {
  const start = useSettingForm<{ value: string }>('hr.work_start', { value: '09:00' })
  const hours = useSettingForm<{ value: number }>('hr.work_hours', { value: 8 })
  const save = async () => {
    const h = Number(hours.v.value)
    if (!start.v.value || !(h >= 1 && h <= 24)) return toast.error('أدخل وقت البداية وعدد ساعات من 1 إلى 24')
    await start.save(); await hours.save()
  }
  return (
    <SettingCard title="الدوام الرسمي" canEdit={canEdit} busy={start.busy || hours.busy} loading={start.loading || hours.loading} onSave={save}>
      <div className="grid gap-4 sm:grid-cols-2">
        <Field label="بداية الدوام" hint="يُسجَّل «متأخر» بعدها بأكثر من 10 دقائق"><Input type="time" disabled={!canEdit} value={String(start.v.value).slice(0, 5)} onChange={(e) => start.setV({ value: e.target.value })} /></Field>
        <Field label="ساعات الدوام اليومية" hint="ما زاد عنها يُحسب وقتاً إضافياً"><Input type="number" min={1} max={24} step={0.5} dir="ltr" disabled={!canEdit} value={hours.v.value} onChange={(e) => hours.setV({ value: Number(e.target.value) })} /></Field>
      </div>
    </SettingCard>
  )
}

function InventoryTab({ canEdit }: { canEdit: boolean }) {
  const { v, setV, save, busy, loading } = useSettingForm<{ value: boolean }>('sales.allow_credit', { value: true })
  const lot = useSettingForm<{ value: string }>('inventory.lot_order', { value: 'fifo' })
  const isSuperAdmin = useAuth((s) => s.profile?.role.code === 'super_admin')
  return (
    <div className="space-y-5">
    <PosDiscountCard />
    <InventoryColorRulesCard canEdit={canEdit && isSuperAdmin} />
    <SettingCard title="دفعات التسعيرة" canEdit={canEdit} busy={lot.busy} onSave={lot.save}>
      <Field label="ترتيب صرف المخزون بين الدفعات" hint="عند اختلاف سعر الشراء لنفس المنتج: أي دفعة تُباع وتُحوَّل أولاً؟">
        <Select disabled={!canEdit} value={lot.v.value} onChange={(e) => lot.setV({ value: e.target.value })}>
          <option value="fifo">الأقدم أولاً (FIFO) — الموصى به</option><option value="lifo">الأحدث أولاً (LIFO)</option></Select>
      </Field>
      <p className="text-xs text-brand-300">يسري على المبيعات والتحويلات والتالف الجديدة فقط، ولا يغيّر ما صُرف سابقاً.</p>
    </SettingCard>
    <SettingCard title="المخزون والبيع" canEdit={canEdit} busy={busy} loading={loading} onSave={save}>
      <label className="flex items-center gap-3 text-sm"><input type="checkbox" className="h-5 w-5 accent-brand-700" disabled={!canEdit} checked={!!v.value} onChange={(e) => setV({ value: e.target.checked })} /> السماح بالبيع الآجل للعملاء من شاشة نقطة البيع</label>
      <div className="rounded-xl bg-cream-100 p-3 text-xs text-brand-500">• الرصيد السالب للمخزون ممنوع دائماً (مفروض من قاعدة البيانات).<br />• الحد الأدنى للمخزون يُحدَّد لكل منتج من صفحة المنتجات، وتصل تنبيهات الانخفاض تلقائياً.</div>
    </SettingCard>
    </div>
  )
}

/** ضريبة نقطة البيع حسب طريقة الدفع — يغيّرها مدير النظام فقط (مفروض من الخادم) */
function PosTaxCard() {
  const isAdmin = useAuth((s) => s.profile?.role.code === 'super_admin')
  const qc = useQueryClient()
  const { v, setV, save, busy, loading } = useSettingForm<PosTaxSetting>('tax.pos_payments', { cash: false, transfer: false, credit: true })
  const row = (label: string, on: boolean, set?: (x: boolean) => void) => (
    <label className={clsx('flex items-center gap-2 rounded-xl border p-3 text-sm font-semibold', on ? 'border-brand-700 bg-brand-50' : 'border-cream-300', (!set || !isAdmin) && 'cursor-not-allowed opacity-80')}>
      <input type="checkbox" className="accent-brand-700" checked={on} disabled={!set || !isAdmin} onChange={(e) => set?.(e.target.checked)} />{label}
    </label>
  )
  return (
    <SettingCard title="ضريبة نقطة البيع حسب طريقة الدفع" canEdit={isAdmin} busy={busy} loading={loading} onSave={async () => { await save(); void qc.invalidateQueries({ queryKey: ['pos-tax-types'] }) }}>
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {row('شبكة (دائماً)', true)}
        {row('نقدي', !!v.cash, (cash) => setV({ ...v, cash }))}
        {row('تحويل', !!v.transfer, (transfer) => setV({ ...v, transfer }))}
        {row('آجل (عند التحصيل)', v.credit !== false, (credit) => setV({ ...v, credit }))}
      </div>
      <p className="text-xs text-brand-300">تُضاف نسبة الضريبة فوق صافي الفاتورة بعد الخصم للطرق المحددة. البيع الآجل: تُضاف ضريبة المتبقي عند تحصيله من العميل بأي طريقة، نقداً أو تحويلاً أو شبكة. عند تحديد النقد والتحويل معاً تُحتسب على الفاتورة كلها وقت البيع. يسري على الفواتير الجديدة فقط.</p>
    </SettingCard>
  )
}

/** طريقة احتساب الضريبة — يغيّرها مدير النظام فقط (مفروض من الخادم) */
function TaxModeCard() {
  const isAdmin = useAuth((s) => s.profile?.role.code === 'super_admin')
  const qc = useQueryClient()
  const { v, setV, save, busy, loading } = useSettingForm<{ value: boolean }>('tax.prices_include', { value: true })
  return (
    <SettingCard title="طريقة احتساب الضريبة" canEdit={isAdmin} busy={busy} loading={loading} onSave={async () => { await save(); qcTaxReset(); qc.invalidateQueries({ queryKey: ['tax-inclusive'] }) }}>
      <div className="grid gap-3 sm:grid-cols-2">
        {[
          { val: true, t: 'الأسعار شاملة الضريبة', d: 'سعر 10 ر.ع يدفعه الزبون 10، والضريبة مستخرجة منه (0.476 بنسبة 5%).' },
          { val: false, t: 'الضريبة تُضاف فوق السعر', d: 'سعر 10 ر.ع يدفعه الزبون 10.500 (+0.500 ضريبة بنسبة 5%).' },
        ].map((o) => (
          <label key={String(o.val)} className={clsx('cursor-pointer rounded-xl border p-3 text-sm', v.value === o.val ? 'border-brand-700 bg-brand-50' : 'border-cream-300', !isAdmin && 'cursor-not-allowed opacity-80')}>
            <div className="flex items-center gap-2 font-semibold"><input type="radio" className="accent-brand-700" disabled={!isAdmin} checked={v.value === o.val} onChange={() => setV({ value: o.val })} />{o.t}</div>
            <p className="mt-1 text-xs text-brand-400">{o.d}</p>
          </label>
        ))}
      </div>
      <p className="text-xs text-brand-300">يسري على عروض الأسعار وأوامر البيع. ضريبة نقطة البيع لها إعدادها المستقل أعلاه. {isAdmin ? '' : 'التغيير متاح لمدير النظام فقط.'}</p>
    </SettingCard>
  )
}
const qcTaxReset = () => { try { localStorage.removeItem('hashim.tax_inclusive') } catch { /* ignore */ } }

/** ألوان المخزون: قاعدة افتراضية + قواعد مخصّصة لكل فرع/بوث، مخزّنة في جدول inventory_color_rules */
function InventoryColorRulesCard({ canEdit }: { canEdit: boolean }) {
  const qc = useQueryClient()
  const { data: branches } = useBranches()
  const { data: rules, isLoading } = useQuery({
    queryKey: ['inventory-color-rules', 'settings'],
    queryFn: async () => { const { data, error } = await supabase.from('inventory_color_rules').select('branch_id, red_max, yellow_max'); if (error) throw error; return data ?? [] },
  })
  const [rows, setRows] = useState<Record<string, { red_max: number; yellow_max: number }>>({})
  const [addingBranch, setAddingBranch] = useState('')
  const [busyKey, setBusyKey] = useState<string | null>(null)
  useEffect(() => {
    if (!rules) return
    const m: Record<string, { red_max: number; yellow_max: number }> = {}
    rules.forEach((r) => { m[r.branch_id ?? 'default'] = { red_max: Number(r.red_max), yellow_max: Number(r.yellow_max) } })
    setRows(m)
  }, [rules])

  const save = async (branchId: string | null) => {
    const key = branchId ?? 'default'
    const row = rows[key]
    if (!row) return
    if (!(row.red_max >= 0) || !(row.yellow_max >= row.red_max)) return toast.error('حد الأصفر يجب أن يكون أكبر من أو يساوي حد الأحمر')
    setBusyKey(key)
    const { error } = await supabase.rpc('fn_inventory_color_rule_set', { p_branch: branchId, p_red_max: row.red_max, p_yellow_max: row.yellow_max })
    setBusyKey(null)
    if (error) return toast.error(errMsg(error))
    toast.success('تم الحفظ')
    qc.invalidateQueries({ queryKey: ['inventory-color-rules'] })
  }
  const remove = async (branchId: string) => {
    setBusyKey(branchId)
    const { error } = await supabase.rpc('fn_inventory_color_rule_delete', { p_branch: branchId })
    setBusyKey(null)
    if (error) return toast.error(errMsg(error))
    toast.success('تم حذف القاعدة المخصصة — سيُستخدم الحد الافتراضي')
    qc.invalidateQueries({ queryKey: ['inventory-color-rules'] })
  }

  const customized = new Set(Object.keys(rows).filter((k) => k !== 'default'))
  const available = branches?.filter((b) => !customized.has(b.id)) ?? []

  if (isLoading) return <FormCardSkeleton fields={3} />
  return (
    <div className="card space-y-4 p-6">
      <h3 className="font-bold text-brand-800">ألوان المخزون</h3>
      <p className="text-xs text-brand-300">أحمر = الكمية ≤ حد الأحمر، أصفر = بين الحدين، أخضر = فوق حد الأصفر. القاعدة الافتراضية تسري على كل فرع أو بوث لا يملك قاعدة خاصة به.</p>
      <ColorRuleRow label="الافتراضي (كل الفروع والبوثات بلا تخصيص)" row={rows.default} canEdit={canEdit} busy={busyKey === 'default'}
        onChange={(r) => setRows({ ...rows, default: r })} onSave={() => save(null)} />
      {branches?.filter((b) => customized.has(b.id)).map((b) => (
        <ColorRuleRow key={b.id} label={b.name} row={rows[b.id]} canEdit={canEdit} busy={busyKey === b.id}
          onChange={(r) => setRows({ ...rows, [b.id]: r })} onSave={() => save(b.id)} onDelete={() => remove(b.id)} />
      ))}
      {canEdit && available.length > 0 && (
        <div className="flex items-center gap-2 border-t border-cream-200 pt-3">
          <Select value={addingBranch} onChange={(e) => setAddingBranch(e.target.value)} className="max-w-[260px]">
            <option value="">+ إضافة قاعدة مخصصة لفرع أو بوث...</option>
            {available.map((b) => <option key={b.id} value={b.id}>{b.name}</option>)}
          </Select>
          <Button size="sm" variant="secondary" disabled={!addingBranch}
            onClick={() => { setRows({ ...rows, [addingBranch]: rows.default ?? { red_max: 10, yellow_max: 10 } }); setAddingBranch('') }}>
            إضافة
          </Button>
        </div>
      )}
    </div>
  )
}

function ColorRuleRow({ label, row, canEdit, busy, onChange, onSave, onDelete }: {
  label: string; row?: { red_max: number; yellow_max: number }; canEdit: boolean; busy: boolean
  onChange: (r: { red_max: number; yellow_max: number }) => void; onSave: () => void; onDelete?: () => void
}) {
  const r = row ?? { red_max: 10, yellow_max: 10 }
  return (
    <div className="flex flex-wrap items-end gap-3 rounded-xl bg-cream-50 p-3">
      <div className="min-w-[160px] flex-1 text-sm font-semibold text-brand-700">{label}</div>
      <Field label="أحمر (≤)"><Input type="number" min={0} dir="ltr" className="!w-24" disabled={!canEdit} value={r.red_max} onChange={(e) => onChange({ ...r, red_max: Number(e.target.value) })} /></Field>
      <Field label="أصفر (≤)"><Input type="number" min={0} dir="ltr" className="!w-24" disabled={!canEdit} value={r.yellow_max} onChange={(e) => onChange({ ...r, yellow_max: Number(e.target.value) })} /></Field>
      {canEdit && <Button size="sm" loading={busy} onClick={onSave}><Save className="h-4 w-4" /> حفظ</Button>}
      {canEdit && onDelete && <Button size="sm" variant="ghost" className="text-red-500" disabled={busy} onClick={onDelete}>حذف</Button>}
    </div>
  )
}

/** خصم نقطة البيع: يحدده مدير النظام أو الإدارة الرئيسية فقط ويصل للفروع والبوثات تلقائياً */
function PosDiscountCard() {
  const { isTopManager } = usePermission()
  const qc = useQueryClient()
  const { data } = usePosDiscountSetting()
  const [mode, setMode] = useState<PosDiscountMode>('cap')
  const [cap, setCap] = useState(10)        // سقف خصم الكاشير
  const [unified, setUnified] = useState(10) // الخصم الموحد للجميع
  const [busy, setBusy] = useState(false)
  useEffect(() => {
    if (!data) return
    setMode(data.mode === 'cap' && !data.enabled ? 'off' : data.mode)
    setCap(data.percent); setUnified(data.global_percent)
  }, [data?.mode, data?.enabled, data?.percent, data?.global_percent])
  const save = async () => {
    const percent = mode === 'all' ? unified : cap
    const min = mode === 'all' ? 1 : 10
    if (mode !== 'off' && !(Number.isInteger(percent) && percent >= min && percent <= 100)) return toast.error(`النسبة رقم صحيح من ${min} إلى 100`)
    setBusy(true)
    const { error } = await supabase.rpc('fn_set_pos_discount_mode', { p_mode: mode, p_percent: percent })
    setBusy(false)
    if (error) return toast.error(errMsg(error))
    toast.success('تم حفظ إعداد الخصم لكل الفروع والبوثات')
    qc.invalidateQueries({ queryKey: ['settings', 'pos.discount_percent'] })
  }
  const option = (m: PosDiscountMode, label: string, hint: string) => (
    <label className="flex items-start gap-3 text-sm">
      <input type="radio" name="pos-discount-mode" className="mt-0.5 h-5 w-5 accent-brand-700" disabled={!isTopManager} checked={mode === m} onChange={() => setMode(m)} />
      <span><b>{label}</b><span className="block text-xs text-brand-300">{hint}</span></span>
    </label>
  )
  // الحقل ظاهر دائماً، والكتابة فيه تختار وضعه تلقائياً
  const field = (m: PosDiscountMode, label: string, min: number, value: number, set: (n: number) => void) => (
    <Field label={label} className="ms-8">
      <Input type="number" inputMode="numeric" min={min} max={100} step={1} dir="ltr" className="!w-32" disabled={!isTopManager}
        value={value || ''} onFocus={() => setMode(m)} onChange={(e) => { setMode(m); set(Number(e.target.value)) }} />
    </Field>
  )
  return (
    <SettingCard title="خصم نقطة البيع" canEdit={isTopManager} busy={busy} onSave={save}>
      {option('off', 'إيقاف الخصم', 'لا خصم في نقطة البيع لأي مستخدم.')}
      {option('cap', 'خصم يكتبه الكاشير', 'بحد أقصى تحدده، ومدير النظام والإدارة الرئيسية بلا سقف.')}
      {field('cap', 'سقف خصم الكاشير ٪ (من 10 إلى 100)', 10, cap, setCap)}
      {option('all', 'خصم موحد للجميع', 'يُطبق تلقائياً على كل عملية بيع، ولا يمكن تعديله من نقطة البيع.')}
      {field('all', 'نسبة الخصم الموحد ٪ (من 1 إلى 100)', 1, unified, setUnified)}
    </SettingCard>
  )
}

/** الخروج التلقائي عند الخمول — لمدير النظام فقط؛ يسري على كل المستخدمين بمن فيهم المدير */
function IdleLogoutCard() {
  const isAdmin = useAuth((s) => s.profile?.role.code === 'super_admin')
  const qc = useQueryClient()
  const { v, setV, save, busy, loading } = useSettingForm<IdleSetting>(IDLE_KEY, { enabled: false, minutes: 30, pos: true })
  const minutes = Number(v.minutes)
  const onSave = async () => {
    if (v.enabled && !(Number.isInteger(minutes) && minutes >= 1 && minutes <= 1440)) return toast.error('المدة رقم صحيح من 1 إلى 1440 دقيقة')
    await save()
    try { localStorage.setItem('hashim.idle_cfg', JSON.stringify({ enabled: !!v.enabled, minutes: minutes || 30, pos: v.pos !== false })) } catch { /* ignore */ }
    qc.invalidateQueries({ queryKey: ['setting', IDLE_KEY] })
  }
  return (
    <SettingCard title="تسجيل الخروج التلقائي عند الخمول" canEdit={isAdmin} busy={busy} loading={loading} onSave={onSave}>
      <label className="flex items-center gap-3 text-sm">
        <input type="checkbox" className="h-5 w-5 accent-brand-700" disabled={!isAdmin} checked={!!v.enabled} onChange={(e) => setV({ ...v, enabled: e.target.checked })} />
        تفعيل الخروج التلقائي إذا بقي النظام خاملاً
      </label>
      <Field label="مدة الخمول قبل الخروج (بالدقائق)" hint="من 1 إلى 1440 دقيقة. الخمول = عدم تحريك الماوس أو اللمس أو الكتابة.">
        <Input type="number" inputMode="numeric" min={1} max={1440} step={1} dir="ltr" className="!w-32" disabled={!isAdmin || !v.enabled}
          value={v.minutes || ''} onChange={(e) => setV({ ...v, minutes: Number(e.target.value) })} />
      </Field>
      <label className="flex items-start gap-3 text-sm">
        <input type="checkbox" className="mt-0.5 h-5 w-5 accent-brand-700" disabled={!isAdmin || !v.enabled} checked={v.pos !== false} onChange={(e) => setV({ ...v, pos: e.target.checked })} />
        <span><b>يشمل شاشات نقاط البيع</b><span className="block text-xs text-brand-300">أزل العلامة ليبقى الكاشير داخل شاشة نقطة البيع مهما طال التوقف. بقية الشاشات لا تتأثر.</span></span>
      </label>
      <div className="rounded-xl bg-cream-100 p-3 text-xs text-brand-500">
        • يسري على جميع المستخدمين حتى مدير النظام، في كل الأجهزة، ويشمل إغلاق التطبيق وفتحه بعد انتهاء المدة.<br />
        • قبل الخروج بـ 30 ثانية يظهر تنبيه، وأي حركة تُلغي الخروج.<br />
        • إن شملت نقاط البيع فاختر مدة أطول من فترات التوقف المعتادة حتى لا تُقطع عملية بيع.<br />
        • يصل التغيير إلى الأجهزة المفتوحة خلال دقيقتين.{isAdmin ? '' : <><br />التغيير متاح لمدير النظام فقط.</>}
      </div>
    </SettingCard>
  )
}
