import { fromGrams, qtySum, qtyText, toGrams, useWeights } from '@/hooks/useWeights'
import { usePosTaxTypes } from '@/hooks/useTaxMode'
import { useInPane } from '@/features/dashboard/workspace/PaneContext'
import { useEffect, useMemo, useRef, useState } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { ArrowRight, Camera, ChevronDown, Minus, Plus, Search, ShoppingCart, Trash2, XCircle, LogOut, WifiOff, RefreshCw, FileSignature } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { useAuth } from '@/store/auth.store'
import { computeSale, useCart, withCardTax } from '@/store/cart.store'
import { useCategories, useOpenShift, usePaymentMethods } from '@/hooks/useLookups'
import { useDebounce } from '@/hooks/useDebounce'
import { fmtMoney, fmtNum, round2 } from '@/lib/formatters'
import { isNative, scanBarcode } from '@/lib/platform'
import { enqueueSale, isNetworkError, onSynced, startOfflineSync, useOffline, withCache } from '@/lib/offline'
import { OfflineQueueDialog } from '../components/OfflineQueueDialog'
import { Button } from '@/components/ui/Button'
import { Input } from '@/components/ui/Field'
import { ReceiptModal, type ReceiptData } from '@/components/shared/Receipt'
import { OpenShiftPanel } from '../components/ShiftGate'
import { CloseShiftDialog } from '../components/CloseShiftDialog'
import { PaymentDialog, type PaymentLine } from '../components/PaymentDialog'
import { PosSkeleton, Skeleton } from '@/components/ui/Skeleton'
import { useMaxDiscountPct, usePosDiscountSetting } from '@/hooks/usePosDiscount'

export default function PosPage() {
  const userId = useAuth((s) => s.session?.user.id)
  const profile = useAuth((s) => s.profile)
  const { data: shift, isLoading } = useOpenShift(userId)
  if (isLoading) return <PosSkeleton />
  if (!shift) return <OpenShiftPanel />
  return <PosScreen shift={shift} cashier={profile?.full_name ?? ''} branchName={profile?.branch.name ?? ''} />
}

function PosScreen({ shift, cashier, branchName }: { shift: any; cashier: string; branchName: string }) {
  const qc = useQueryClient()
  const inPane = useInPane()   // داخل مساحة العمل: تخطيط مضغوط
  const discountLimit = useMaxDiscountPct()   // null = بلا سقف
  const cart = useCart()
  const barcodeRef = useRef<HTMLInputElement>(null)
  const [search, setSearch] = useState('')
  const [cartOpen, setCartOpen] = useState(false)   // الهاتف فقط
  const [extras, setExtras] = useState(false)
  const [category, setCategory] = useState('')
  const [payOpen, setPayOpen] = useState(false)
  const [busy, setBusy] = useState(false)
  const [closeOpen, setCloseOpen] = useState(false)
  const [receipt, setReceipt] = useState<ReceiptData | null>(null)
  const dSearch = useDebounce(search.trim(), 250)
  const { data: cats } = useCategories()
  const [queueOpen, setQueueOpen] = useState(false)
  const [invoiceNote, setInvoiceNote] = useState('')
  const off = useOffline()

  useEffect(() => {
    startOfflineSync()
    return onSynced((n) => {
      toast.success(`تم رفع ${n} عملية بيع تمت دون اتصال`)
      ;['pos-stock', 'sales', 'sales_orders'].forEach((k) => qc.invalidateQueries({ queryKey: [k] }))
    })
  }, [qc])

  // نسخة كاملة من المنتجات: البحث والفئات والباركود منها مباشرة، وتتجدد كل دقيقتين كأسعار البيع
  const { data: allProducts, isLoading: allLoading } = useQuery({
    queryKey: ['pos-all-products'], refetchInterval: 120_000, networkMode: 'always',
    queryFn: () => withCache('pos-all-products', async () => {
      const { data, error } = await supabase.from('products').select('id,name,barcode,sku,retail_price,image_url,category_id,tax:tax_rates(rate)').eq('is_active', true).order('name').limit(5000)
      if (error) throw error
      return (data ?? []) as any[]
    }),
  })
  const localFilter = (q: string, cat: string) => (allProducts ?? []).filter((p: any) => (!cat || p.category_id === cat)
    && (!q || `${p.name} ${p.barcode ?? ''} ${p.sku ?? ''}`.toLowerCase().includes(q.toLowerCase()))).slice(0, 60)

  // الخادم يعيد 1000 صف كحد أقصى: عند بلوغه قد تكون النسخة ناقصة فيُبحث في الخادم
  const localReady = !!allProducts && allProducts.length < 1000

  // المنتجات
  const localProducts = useMemo(() => (localReady ? localFilter(dSearch, category) : undefined), [localReady, allProducts, dSearch, category]) // eslint-disable-line
  const { data: remoteProducts, isLoading: remoteLoading } = useQuery({
    queryKey: ['pos-products', dSearch, category, off.online],
    enabled: !allLoading && !localReady,
    networkMode: 'always',
    queryFn: async () => {
      if (!navigator.onLine && allProducts) return localFilter(dSearch, category)
      let q = supabase
        .from('products')
        .select('id,name,barcode,sku,retail_price,image_url,tax:tax_rates(rate)')
        .eq('is_active', true)
        .order('name')
        .limit(60)
      if (category) q = q.eq('category_id', category)
      if (dSearch) q = q.or(`name.ilike.%${dSearch}%,barcode.ilike.%${dSearch}%,sku.ilike.%${dSearch}%`)
      const { data, error } = await q
      if (error) { if (isNetworkError(error) && allProducts) return localFilter(dSearch, category); throw error }
      return data ?? []
    },
  })
  const products: any[] | undefined = localProducts ?? remoteProducts
  const isLoading = allLoading || (!localReady && remoteLoading)

  // مخزون الفرع (المتاح = الحالي - المحجوز)
  const { data: stock } = useQuery({
    queryKey: ['pos-stock', shift.branch_id],
    refetchInterval: 60_000,   // التحديث اللحظي (مصفّى على الفرع) يغطي البيع؛ هذا احتياط فقط
    networkMode: 'always',
    queryFn: () => withCache(`pos-stock:${shift.branch_id}`, async () => {
      const { data, error } = await supabase
        .from('stock_balances')
        .select('product_id,qty_on_hand,qty_reserved')
        .eq('branch_id', shift.branch_id)
      if (error) throw error
      const m: Record<string, number> = {}
      data?.forEach((r) => {
        m[r.product_id] = Number(r.qty_on_hand) - Number(r.qty_reserved)
      })
      return m
    }),
  })

  // سعر بيع الدفعة التي ستُباع أولاً (إن حُدِّد لها سعر خاص من صفحة التسعيرة)
  const { data: sellPrices } = useQuery({
    queryKey: ['pos-sell-prices', shift.branch_id],
    refetchInterval: 120_000,
    networkMode: 'always',
    queryFn: () => withCache(`pos-sell-prices:${shift.branch_id}`, async () => {
      const { data, error } = await supabase.from('v_current_sell_price').select('product_id,sell_price').eq('branch_id', shift.branch_id)
      if (error) throw error
      const m: Record<string, number> = {}
      data?.forEach((r: any) => { if (r.sell_price != null) m[r.product_id] = Number(r.sell_price) })
      return m
    }),
  })
  const priceOf = (p: any) => sellPrices?.[p.id] ?? Number(p.retail_price)
  const available = (id: string) => stock?.[id] ?? 0
  const { data: methods } = usePaymentMethods()
  const posDiscount = usePosDiscountSetting().data
  const forced = posDiscount?.mode === 'off' || posDiscount?.mode === 'all'   // لا خصم يدوي
  const globalPct = posDiscount?.mode === 'all' ? posDiscount.global_percent : 0
  // ما يُحتسب ويُرسل فعلياً: في الوضع الإجباري يُهمل أي خصم يدوي
  const saleItems = useMemo(() => (forced ? cart.items.map((i) => ({ ...i, discount: 0 })) : cart.items), [cart.items, forced])
  const headerDiscount = useMemo(() => {
    if (!forced) return cart.headerDiscount
    const gross = saleItems.reduce((n, i) => n + i.qty * i.unit_price, 0)
    return Math.floor(gross * globalPct * 10 + 1e-6) / 1000
  }, [forced, cart.headerDiscount, saleItems, globalPct])
  const totals = useMemo(() => computeSale(saleItems, headerDiscount), [saleItems, headerDiscount])
  // إن كان النقد خاضعاً للضريبة يظهر الصافي شاملاً لها من السلة مباشرة
  const taxTypes = usePosTaxTypes()
  const cashTaxed = taxTypes.includes('cash') && totals.rate > 0
  const withTax = withCardTax(totals.net, totals.rate)
  const due = cashTaxed ? withTax : totals.net
  const discountOver = !forced && discountLimit != null && totals.gross > 0 && (totals.discount / totals.gross) * 100 > discountLimit + 0.001

  const weights = useWeights()
  const addProduct = (p: any) => {
    const max = available(p.id)
    if (max <= 0) return toast.error(`نفدت الكمية: ${p.name}`)
    const have = inCart(p.id) ?? 0
    const err = cart.add({
      product_id: p.id,
      name: p.name,
      barcode: p.barcode,
      unit_price: priceOf(p),
      tax_rate: Number(p.tax?.rate ?? 0),
      max_qty: max,
    }, weights[p.id] ? Math.min(1, Math.max(max - have, 0)) || 1 : 1) // منتج وزن: أقل من كيلو متبقٍّ يُضاف كما هو
    if (err) toast.error(err)
  }

  const findByBarcode = async (code: string, quiet = false) => {
    const c = code.trim()
    if (!c) return
    let p: any
    const all = allProducts ?? []
    // كما في الخادم: الباركود أولاً ثم رمز الصنف. ما لا يوجد محلياً (منتج أضيف للتو) يُطلب من الخادم
    if (localReady || !navigator.onLine) p = all.find((x: any) => x.barcode === c) ?? all.find((x: any) => x.sku === c)
    if (!p && navigator.onLine) {
      // eq منفصلة حتى لا تكسر الفواصل والأقواس في نص البحث صيغة الاستعلام
      for (const col of ['barcode', 'sku']) {
        const { data } = await supabase.from('products').select('id,name,barcode,sku,retail_price,tax:tax_rates(rate)')
          .eq('is_active', true).eq(col, c).maybeSingle()
        if (data) { p = data; break }
      }
    }
    if (p) { addProduct(p); setSearch('') }
    else if (!quiet) toast.error('الباركود غير موجود')
  }

  const scanCamera = async () => {
    try {
      const code = await scanBarcode()
      if (code) await findByBarcode(code)
    } catch (e) {
      toast.error(errMsg(e))
    }
  }

  // اللابتوب: التركيز على البحث لقارئ USB (في الهاتف لا، حتى لا تظهر لوحة المفاتيح)
  useEffect(() => {
    if (window.matchMedia('(pointer: fine)').matches && !inPane) barcodeRef.current?.focus()
  }, [])
  useEffect(() => { if (!cart.items.length) { setCartOpen(false); setExtras(false) } }, [cart.items.length])
  const count = qtySum(weights, cart.items)
  // زر + و− لمنتج الوزن: 50 جرام في كل ضغطة
  const stepOf = (id: string) => (weights[id] ? fromGrams(50, weights[id]) : 1)
  const inCart = (id: string) => cart.items.find((i) => i.product_id === id)?.qty

  // إيصال محلي لبيع محفوظ دون اتصال (يُرفع لاحقاً بنفس client_ref)
  const offlineReceipt = (ref: string, payments: PaymentLine[], sums: { tax: number; total: number }) => {
    const paid = payments.reduce((a, p) => a + p.amount, 0), recv = payments.reduce((a, p) => a + p.received_amount, 0)
    const mName = (id: string) => qc.getQueryData<any[]>(['payment_methods'])?.find((m) => m.id === id)?.name ?? ''
    setReceipt({
      invoice_no: `OFF-${ref.slice(0, 8).toUpperCase()}`, invoice_date: new Date().toISOString(), branch: branchName, cashier,
      customer: cart.customer?.name,
      items: saleItems.map((i) => ({ product_id: i.product_id, name: i.name, qty: i.qty, unit_price: i.unit_price, line_total: i.qty * i.unit_price - i.discount })),
      subtotal: totals.gross, discount: totals.discount, tax_amount: sums.tax, total: sums.total, paid_amount: paid,
      change_amount: Math.max(recv - paid, 0), remaining: Math.max(sums.total - paid, 0),
      payments: payments.map((p) => ({ method: mName(p.payment_method_id), amount: p.amount })),
      note: invoiceNote || null,
    } as ReceiptData)
    // خصم الكميات من نسخة المخزون المحلية حتى لا يُباع ما نفد
    qc.setQueryData<Record<string, number>>(['pos-stock', shift.branch_id], (m) => {
      if (!m) return m
      const n = { ...m }; cart.items.forEach((i) => { n[i.product_id] = (n[i.product_id] ?? 0) - i.qty }); return n
    })
  }

  const confirmSale = async (payments: PaymentLine[], sums: { tax: number; total: number }) => {
    // فصل المهام: حد الخصم لغير المدراء (يُفرض في الخادم أيضاً؛ هنا نمنعه قبل الحفظ حتى لا يُرفض البيع دون اتصال لاحقاً)
    const paidNow = payments.reduce((s, p) => s + p.amount, 0)
    const needsCustomer = sums.total - paidNow > 0.0005 || payments.some((p) => ['transfer', 'bank'].includes(methods?.find((m) => m.id === p.payment_method_id)?.type ?? ''))
    if (needsCustomer && !cart.customer?.phone) return toast.error('أدخل اسم العميل ورقم جواله (مطلوب للشبكة والتحويل والآجل)')
    if (!forced && discountLimit != null && totals.gross > 0 && (totals.discount / totals.gross) * 100 > discountLimit + 0.001) {
      return toast.error(`الخصم يتجاوز السقف الذي حدده المدير. أقصى نسبة خصم ٪: ${discountLimit}`)
    }
    setBusy(true)
    const client_ref = crypto.randomUUID()
    const payload = {
      client_ref,
      sales_order_id: cart.salesOrder?.id ?? null,
      customer_id: cart.customer?.id ?? null,
      customer_name: cart.customer?.name ?? null,
      customer_phone: cart.customer?.phone ?? null,
      note: invoiceNote || null,
      discount: headerDiscount,
      tax_on_top: true, tax_types: taxTypes, // الضريبة تُضاف فوق الصافي حسب طريقة الدفع (patch_49)
      items: saleItems.map((i) => ({
        product_id: i.product_id,
        qty: i.qty,
        unit_price: i.unit_price,
        discount: i.discount,
      })),
      payments,
    }
    const { data, error } = navigator.onLine ? await supabase.rpc('fn_create_sale', { p: payload }) : { data: null, error: new Error('offline') }
    setBusy(false)
    if (error) {
      if (/TAX_RULE_CHANGED/.test(error.message)) { setPayOpen(false); void qc.invalidateQueries({ queryKey: ['pos-tax-types'] }) }
      if (!isNetworkError(error)) return toast.error(errMsg(error))
      // لا اتصال: حفظ البيع في الطابور وطباعة إيصال مؤقت
      if (payload.sales_order_id || payments.some((p) => p.currency_code)) return toast.error('أوامر البيع والدفع بعملة أجنبية تحتاج اتصالاً بالإنترنت')
      if (sums.total - payments.reduce((a, p) => a + p.amount, 0) > 0.0005) return toast.error('البيع الآجل يحتاج اتصالاً للتحقق من حد الائتمان')
      await enqueueSale(payload, sums.total)
      offlineReceipt(client_ref, payments, sums)
      toast.info('لا يوجد اتصال — حُفظ البيع وسيُرفع تلقائياً عند عودة الإنترنت')
      cart.clear(); setInvoiceNote(''); setPayOpen(false)
      return
    }

    // جلب الفاتورة كاملة للطباعة
    const { data: inv } = await supabase
      .from('sales_invoices')
      .select(
        '*, items:sales_invoice_items(product_id,qty,unit_price,line_total,product:products(name)), pays:sales_payments(amount,method:payment_methods(name)), customer:customers(name)',
      )
      .eq('id', data.id)
      .single()
    if (inv) {
      setReceipt({
        invoice_no: inv.invoice_no,
        invoice_date: inv.invoice_date,
        branch: branchName,
        cashier,
        customer: inv.customer?.name,
        items: inv.items.map((i: any) => ({
          product_id: i.product_id, name: i.product?.name,
          qty: Number(i.qty),
          unit_price: Number(i.unit_price),
          line_total: Number(i.line_total),
        })),
        subtotal: Number(inv.subtotal),
        discount: Number(inv.discount),
        tax_amount: Number(inv.tax_amount),
        total: Number(inv.total),
        paid_amount: Number(inv.paid_amount),
        change_amount: Number(inv.change_amount),
        remaining: Number(inv.remaining),
        payments: inv.pays.map((p: any) => ({ method: p.method?.name, amount: Number(p.amount) })),
        note: inv.note,
        credit_tax: round2(withCardTax(Number(inv.remaining), Number(inv.credit_tax_rate)) - Number(inv.remaining)),
      })
    }
    toast.success(`تم البيع: ${data.invoice_no}`)
    cart.clear()
    setInvoiceNote('')
    setPayOpen(false)
    ;['pos-stock', 'sales', 'sales_orders'].forEach((k) => qc.invalidateQueries({ queryKey: [k] }))
  }

  return (
    <div className={`relative grid h-full min-h-0 grid-cols-1 grid-rows-[minmax(0,1fr)] ${inPane ? '' : 'lg:grid-cols-[minmax(0,1fr)_420px]'}`}>
      {/* المنتجات */}
      <section className="flex min-h-0 min-w-0 flex-col p-3">
        <div className="mb-3 flex gap-2">
          <div className="relative min-w-0 flex-1">
            <Search className="pointer-events-none absolute start-3 top-3.5 h-5 w-5 text-stone-400" />
            <Input
              ref={barcodeRef}
              data-pos-search
              className="h-12 ps-11 !text-base"
              placeholder="ابحث بالاسم أو امسح الباركود"
              enterKeyHint="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              onKeyDown={(e) => e.key === 'Enter' && findByBarcode(search, !/^[\w-]+$/.test(search.trim()))}
            />
          </div>
          {(isNative() || !!navigator.mediaDevices?.getUserMedia) && (
            <Button variant="secondary" className="h-12 w-12 shrink-0 !px-0" aria-label="مسح بالكاميرا" onClick={scanCamera}>
              <Camera className="h-5 w-5" />
            </Button>
          )}
        </div>

        <div className="seg mb-3 w-full shrink-0">
          {[{ id: '', name: 'الكل' }, ...(cats ?? [])].map((c) => (
            <button key={c.id} data-on={category === c.id} onClick={() => setCategory(c.id)} className="!py-2">{c.name}</button>
          ))}
        </div>

        <div className="min-h-0 flex-1 overflow-y-auto">
          {isLoading ? (
            <div className={`grid auto-rows-max gap-2 ${inPane ? 'grid-cols-[repeat(auto-fill,minmax(130px,1fr))]' : 'grid-cols-2 sm:grid-cols-3 xl:grid-cols-4 2xl:grid-cols-5'}`} role="status" aria-label="جارٍ التحميل">
              {Array.from({ length: 12 }).map((_, i) => (
                <div key={i} className="card space-y-2 p-3"><Skeleton className="h-16 w-full !rounded-xl" /><Skeleton className="h-3.5 w-4/5" /><Skeleton className="h-3 w-1/2" /></div>
              ))}
            </div>
          ) : (
            <div className={`grid auto-rows-max gap-2 ${inPane ? 'grid-cols-[repeat(auto-fill,minmax(130px,1fr))]' : 'grid-cols-2 sm:grid-cols-3 xl:grid-cols-4 2xl:grid-cols-5'}`}>
              {products?.map((p: any) => {
                const q = available(p.id)
                return (
                  <button
                    key={p.id}
                    onClick={() => addProduct(p)}
                    disabled={q <= 0}
                    className={`card relative flex flex-col overflow-hidden text-start transition hover:border-brand-400 active:scale-[.97] disabled:opacity-40 ${inCart(p.id) ? '!border-gold-500 ring-2 ring-gold-200' : ''}`}
                  >
                    <div className="flex h-24 w-full items-center justify-center bg-cream-200 text-3xl font-bold text-gold-600 lg:h-28">
                      {p.image_url ? <img src={p.image_url} alt="" className="h-full w-full object-cover" /> : p.name.trim().charAt(0)}
                    </div>
                    {!!inCart(p.id) && <span className="absolute end-2 top-2 flex h-7 min-w-7 items-center justify-center rounded-full bg-brand-800 px-2 text-sm font-bold text-gold-100">{qtyText(weights, p.id, inCart(p.id))}</span>}
                    <div className="flex flex-1 flex-col p-2">
                      <div className="line-clamp-2 text-sm font-semibold leading-tight">{p.name}</div>
                      <div className="mt-auto flex items-center justify-between pt-1">
                        <b className="text-brand-700">{fmtMoney(priceOf(p))}</b>
                        <span className={`text-[11px] ${q <= 0 ? 'text-red-600' : 'text-stone-400'}`}>
                          {q <= 0 ? 'نافد' : `متاح ${qtyText(weights, p.id, q)}`}
                        </span>
                      </div>
                    </div>
                  </button>
                )
              })}
              {!products?.length && <div className="col-span-full p-10 text-center text-stone-400">لا توجد منتجات</div>}
            </div>
          )}
        </div>
        {/* شريط السلة للهاتف */}
        <button onClick={() => setCartOpen(true)} className={`mt-2 flex shrink-0 items-center gap-3 rounded-2xl bg-gradient-to-l from-brand-800 to-brand-950 px-4 py-3.5 text-cream-100 ${inPane ? '' : 'lg:hidden'}`}>
          <ShoppingCart className="h-5 w-5 text-gold-300" />
          <span className="font-bold">السلة ({count})</span>
          <b className="ms-auto text-lg text-gold-200">{fmtMoney(due)}</b>
        </button>
      </section>

      {/* السلة */}
      <aside className={`min-h-0 flex-col border-s border-cream-300 bg-surface ${inPane ? (cartOpen ? 'absolute inset-0 z-30 flex' : 'hidden') : `lg:static lg:z-auto lg:flex ${cartOpen ? 'fixed inset-0 z-30 flex' : 'hidden'}`}`}>
        <div className="flex items-center justify-between border-b border-cream-200 px-4 py-2.5">
          <div className="flex items-center gap-2">
            <button aria-label="العودة للمنتجات" onClick={() => setCartOpen(false)} className={`rounded-lg p-2 ${inPane ? '' : 'lg:hidden'}`}><ArrowRight className="h-5 w-5" /></button>
            <b>السلة ({cart.items.length})</b>
            {cart.salesOrder && <span className="flex items-center gap-1 rounded-full bg-gold-100 px-2 py-0.5 text-[11px] font-semibold text-gold-800"><FileSignature className="h-3 w-3" />{cart.salesOrder.no}</span>}
            {(!off.online || off.pending + off.failed > 0) && (
              <button onClick={() => setQueueOpen(true)} className={`flex items-center gap-1 rounded-full px-2 py-0.5 text-[11px] font-semibold ${off.failed ? 'bg-red-100 text-red-700' : 'bg-amber-100 text-amber-800'}`}>
                {off.online ? <RefreshCw className={`h-3 w-3 ${off.syncing ? 'animate-spin' : ''}`} /> : <WifiOff className="h-3 w-3" />}
                {off.online ? '' : 'دون اتصال'} {off.pending + off.failed > 0 && `${off.pending + off.failed} معلّقة`}
              </button>)}
          </div>
          <div className="flex gap-1">
            {cart.items.length > 0 && (
              <Button size="sm" variant="ghost" className="text-red-600" onClick={() => { cart.clear(); setInvoiceNote('') }}>
                <XCircle className="h-4 w-4" /> تفريغ
              </Button>
            )}
            <Button size="sm" variant="ghost" onClick={() => setCloseOpen(true)}>
              <LogOut className="h-4 w-4" /> إغلاق الوردية
            </Button>
          </div>
        </div>

        <div className="min-h-0 flex-1 divide-y divide-cream-200 overflow-y-auto">
          {!cart.items.length && <div className="p-10 text-center text-sm text-stone-400">أضف منتجات لبدء عملية البيع</div>}
          {cart.items.map((i) => (
            <div key={i.product_id} className="p-3">
              <div className="flex items-start justify-between gap-2">
                <div className="text-sm font-semibold leading-tight">{i.name}</div>
                <button onClick={() => cart.remove(i.product_id)} className="text-red-500">
                  <Trash2 className="h-4 w-4" />
                </button>
              </div>
              <div className="mt-2 flex items-center gap-2">
                <div className="flex items-center rounded-lg border border-stone-300">
                  <button
                    className="p-3"
                    onClick={() => (i.qty > stepOf(i.product_id) ? cart.setQty(i.product_id, round2(i.qty - stepOf(i.product_id))) : cart.remove(i.product_id))}
                  >
                    <Minus className="h-4 w-4" />
                  </button>
                  <input
                    type="number"
                    className={`${weights[i.product_id] ? 'w-16' : 'w-12'} border-x border-cream-300 py-1 text-center text-sm outline-none`}
                    value={weights[i.product_id] ? toGrams(i.qty, weights[i.product_id]) : i.qty}
                    onChange={(e) => cart.setQty(i.product_id, weights[i.product_id] ? fromGrams(Number(e.target.value), weights[i.product_id]) : Number(e.target.value))}
                  />
                  <button className="p-3" onClick={() => cart.setQty(i.product_id, round2(i.qty + stepOf(i.product_id)))}>
                    <Plus className="h-4 w-4" />
                  </button>
                </div>
                <span className="text-xs text-stone-400">{weights[i.product_id] ? <>جرام · {fmtMoney(i.unit_price, false)} لكل {fmtNum(weights[i.product_id])} جرام</> : <>× {fmtMoney(i.unit_price, false)}</>}</span>
                <input
                  type="number"
                  min={0}
                  placeholder="خصم"
                  disabled={discountLimit === 0 || !(i.unit_price > 0)}
                  className="input !w-20 !px-2 !py-1 text-xs"
                  value={(!forced && i.discount) || ''}
                  onChange={(e) => cart.setDiscount(i.product_id, Number(e.target.value))}
                />
                <b className="ms-auto text-sm">{fmtMoney(i.qty * i.unit_price - (forced ? 0 : i.discount), false)}</b>
              </div>
            </div>
          ))}
        </div>

        <div className="space-y-2 border-t border-cream-300 bg-cream-100 p-4 text-sm">
          <div className="flex justify-between">
            <span>المجموع</span>
            <span>{fmtMoney(totals.gross)}</span>
          </div>
          {cashTaxed && <div className="flex justify-between"><span>ضريبة القيمة المضافة</span><span>{fmtMoney(withTax - totals.net)}</span></div>}
          {totals.discount > 0 && (
            <div className="flex justify-between text-red-600">
              <span>إجمالي الخصم</span>
              <span>- {fmtMoney(totals.discount)}</span>
            </div>
          )}
          <button aria-expanded={extras} onClick={() => setExtras(!extras)} className="flex w-full items-center justify-between py-1 font-semibold text-brand-600">
            <span>خصم وملاحظة</span><ChevronDown className={`h-4 w-4 transition ${extras ? 'rotate-180' : ''}`} />
          </button>
          {(extras || discountOver) && <div className="space-y-2">
          <div className="flex items-center justify-between">
            <span>خصم على الفاتورة</span>
            <input
              type="number"
              min={0}
              disabled={discountLimit === 0}
              className="input !w-28 !py-1 text-end"
              value={headerDiscount || ''}
              onChange={(e) => cart.setHeaderDiscount(Number(e.target.value))}
            />
          </div>
          <div className={`text-[11px] ${discountOver ? 'font-bold text-red-600' : 'text-stone-500'}`}>
            {globalPct ? `خصم موحد ${globalPct}٪ محدد من الإدارة` : posDiscount?.mode === 'off' ? 'الخصم موقوف من الإدارة' : discountLimit === null ? 'خصم بلا سقف (صلاحية الإدارة)' : discountLimit === 0 ? 'الخصم غير مفعّل — يحدد المدير سقف الخصم' : `أقصى خصم مسموح ${discountLimit}٪ (${fmtMoney(Math.floor(totals.gross * discountLimit * 10) / 1000)})`}
          </div>
          <Input placeholder="ملاحظة (تظهر في الفاتورة)" maxLength={500} value={invoiceNote} onChange={(e) => setInvoiceNote(e.target.value)} className="text-sm" />
          </div>}
          <div className="flex justify-between text-2xl font-bold text-brand-700">
            <span>الصافي</span>
            <span>{fmtMoney(due)}</span>
          </div>
          {!cashTaxed && totals.rate > 0 && totals.net > 0 && <div className="flex justify-between text-xs text-stone-500"><span>{taxTypes.includes('credit') ? 'بالشبكة أو الآجل (مع الضريبة)' : 'عند الدفع بالشبكة (مع الضريبة)'}</span><span>{fmtMoney(withTax)}</span></div>}
                    <Button data-hotkey="F10" variant="success" size="lg" className="w-full" disabled={!cart.items.length} onClick={() => setPayOpen(true)}>
            الدفع {fmtMoney(due)}<span className="hidden text-xs opacity-80 lg:inline">(F10)</span>
          </Button>
        </div>
      </aside>

      {payOpen && <PaymentDialog net={totals.net} taxRate={totals.rate} taxTypes={taxTypes} busy={busy} onClose={() => setPayOpen(false)} onConfirm={confirmSale} />}
      {closeOpen && <CloseShiftDialog shiftId={shift.id} onClose={() => setCloseOpen(false)} />}
      {queueOpen && <OfflineQueueDialog onClose={() => setQueueOpen(false)} />}
      <ReceiptModal data={receipt} animate onClose={() => setReceipt(null)} />
    </div>
  )
}
