import { qtyText, weightsNow } from '@/hooks/useWeights'
import { supabase } from '@/lib/supabase'
import { withEmployees } from '@/lib/employeeNames'
import { withNames } from '@/lib/userNames'
import { sumBy } from '@/lib/formatters'
import { fetchCosts } from '@/lib/costs'
import { REQUEST_STATUS, SALE_STATUS, PAY_STATUS, TRANSFER_STATUS, COMMISSION_STATUS, PAYROLL_STATUS, DAMAGE_SOURCE, MOVEMENT_TYPE, statusLabel } from '@/lib/status'
import { matchText } from '@/lib/search'

export interface ReportCtx { from: string; to: string; branch: string; supplier: string; customer: string
  q: string      // نص البحث (اسم منتج / موظف / رقم شيك ...)
  kind: string   // قيمة قائمة التصفية (حالة / نوع / نوع الكشف)
}
export interface ReportCol { key: string; header: string; type?: 'money' | 'num' | 'date' | 'datetime'; value?: (r: any) => string | number | null
  cost?: boolean   // عمود تكلفة شراء: يظهر فقط لمن يملك صلاحية costs:view
}
export interface ReportDef {
  code: string; title: string; group: string; desc: string
  needs?: ('branch' | 'supplier' | 'customer')[]   // فلاتر إلزامية إضافية
  noDates?: boolean
  profit?: boolean                                   // تقرير أرباح: مدير النظام والمحاسب فقط
  cols: ReportCol[]
  totals?: string[]                                  // أعمدة تُجمع في صف الإجمالي
  search?: string                                    // تسمية حقل البحث النصي (يظهر إن وُجدت)
  kinds?: { label: string; options: [string, string][] }   // قائمة تصفية؛ أول خيار هو الافتراضي
  colsFor?: (kind: string) => ReportCol[]            // أعمدة تتغير حسب kind (تتقدّم على cols)
  totalsFor?: (kind: string) => string[]
  lastOf?: string[]                                  // أعمدة تُعرض في صف الإجمالي بقيمة آخر صف (الرصيد الختامي)
  filter?: (r: any, c: ReportCtx) => boolean         // تصفية الصفوف بعد الجلب (بحث / نوع)
  fetch: (c: ReportCtx) => Promise<any[]>
}

const ts = (c: ReportCtx) => ({ a: `${c.from}T00:00:00+04:00`, b: `${c.to}T23:59:59.999+04:00` })
/** تاريخ اليوم بتوقيت عُمان (UTC+4) */
const omanDay = (d: string) => (d.length === 10 ? d : new Date(new Date(d).getTime() + 4 * 3600_000).toISOString().slice(0, 10))
/** كشف الحساب: حركات الفترة فقط، وما قبلها يُجمع في «رصيد سابق» */
const statementRows = (ev: any[], opening: number, c: ReportCtx) => {
  let bal = opening
  const all = ev.map((e) => ({ ...e, day: omanDay(String(e.date)) })).sort((a, b) => a.day.localeCompare(b.day))
  all.filter((e) => e.day < c.from).forEach((e) => { bal += e.debit - e.credit })
  const first = { date: null, desc: 'رصيد سابق قبل الفترة', debit: 0, credit: 0, balance: bal }
  return [first, ...all.filter((e) => e.day >= c.from && e.day <= c.to).map((e) => ({ ...e, balance: (bal += e.debit - e.credit) }))]
}
const monthStart = (d: string) => d.slice(0, 7) + '-01'
const ok = <T,>(r: { data: T | null; error: any }) => { if (r.error) throw r.error; return (r.data ?? []) as any[] }
const names = (r: { data: any; error: any }) => withEmployees(ok(r))

const itemsLabel = (items: any[] | null | undefined) =>
  (items ?? []).map((i) => `${i.product?.name ?? '—'}${weightsNow()[i.product_id] || Number(i.qty) > 1 ? ` × ${qtyText(weightsNow(), i.product_id, i.qty)}` : ''}`).join('، ')
const st = (m: Record<string, [string, any]>, v: unknown) => statusLabel(m, v)
const partyOf = (r: any) => r.customer?.name ?? r.supplier?.name ?? r.employee?.full_name ?? (r.account ? `${r.account.code} — ${r.account.name}` : '')

const branchNames = async () => {
  const { data } = await supabase.from('branches').select('id,name')
  return new Map((data ?? []).map((b: any) => [b.id, b.name]))
}

// صافي الصندوق = المبيعات النقدية − المرتجعات النقدية + فرق الاستبدال النقدي + التحصيل النقدي + الإيرادات الأخرى النقدية − المخصوم من المبيعات
const SALES_EXP_COLS: ReportCol[] = [{ key: 'day', header: 'اليوم', type: 'date' }, { key: 'branch', header: 'الفرع' },
  { key: 'sales', header: 'المبيعات', type: 'money' }, { key: 'expenses', header: 'المصروفات', type: 'money' },
  { key: 'deducted', header: 'المخصوم من المبيعات', type: 'money' }, { key: 'net_box', header: 'صافي الصندوق', type: 'money' },
  { key: 'cash_sales', header: 'المبيعات النقدية', type: 'money' }, { key: 'cash_returns', header: 'المرتجعات النقدية', type: 'money' },
  { key: 'exchange_cash', header: 'فرق الاستبدال النقدي', type: 'money' }, { key: 'collections', header: 'التحصيل النقدي من الآجل', type: 'money' },
  { key: 'other_income', header: 'إيرادات أخرى نقدية', type: 'money' }, { key: 'invoices', header: 'الفواتير', type: 'num' }]

const EMP_COLS: Record<string, ReportCol[]> = {
  summary: [{ key: 'employee', header: 'الموظف' }, { key: 'branch', header: 'الفرع' }, { key: 'invoices', header: 'فواتير البيع', type: 'num' }, { key: 'total', header: 'إجمالي المبيعات', type: 'money' },
    { key: 'returns_count', header: 'عدد المرتجعات', type: 'num' }, { key: 'returns_total', header: 'قيمة المرتجعات', type: 'money' },
    { key: 'exchanges_count', header: 'عدد الاستبدالات', type: 'num' }, { key: 'exchanges_diff', header: 'فرق الاستبدالات', type: 'money' }],
  sales: [{ key: 'doc_no', header: 'رقم الفاتورة' }, { key: 'date', header: 'التاريخ', type: 'datetime' }, { key: 'employee', header: 'الموظف' }, { key: 'branch', header: 'الفرع' },
    { key: 'customer', header: 'العميل' }, { key: 'amount', header: 'الإجمالي', type: 'money' }, { key: 'status', header: 'الحالة' }],
  returns: [{ key: 'doc_no', header: 'رقم المرتجع' }, { key: 'date', header: 'التاريخ', type: 'datetime' }, { key: 'employee', header: 'البائع' }, { key: 'branch', header: 'الفرع' },
    { key: 'ref_no', header: 'الفاتورة الأصلية' }, { key: 'items', header: 'اسم العطر' }, { key: 'amount', header: 'المبلغ المسترد', type: 'money' }],
  exchanges: [{ key: 'doc_no', header: 'رقم الاستبدال' }, { key: 'date', header: 'التاريخ', type: 'datetime' }, { key: 'employee', header: 'البائع' }, { key: 'branch', header: 'الفرع' },
    { key: 'ref_no', header: 'الفاتورة الأصلية' }, { key: 'returned_total', header: 'قيمة المرجَع', type: 'money' }, { key: 'new_total', header: 'قيمة البديل', type: 'money' }, { key: 'difference', header: 'الفرق (+ على العميل)', type: 'money' }],
}
const EMP_TOTALS: Record<string, string[]> = {
  summary: ['invoices', 'total', 'returns_count', 'returns_total', 'exchanges_count', 'exchanges_diff'],
  sales: ['amount'], returns: ['amount'], exchanges: ['returned_total', 'new_total', 'difference'],
}

export const REPORTS: ReportDef[] = [
  // ───────────── المبيعات ─────────────
  { code: 'sales', title: 'تقرير المبيعات', group: 'المبيعات', desc: 'فواتير البيع بالتفصيل',
    totals: ['subtotal', 'discount', 'tax_amount', 'total'],
    cols: [{ key: 'invoice_no', header: 'رقم الفاتورة' }, { key: 'invoice_date', header: 'التاريخ', type: 'datetime' }, { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name },
      { key: 'customer', header: 'العميل', value: (r) => r.customer?.name ?? 'نقدي' }, { key: 'seller', header: 'موظف البيع', value: (r) => r.seller?.full_name },
      { key: 'subtotal', header: 'الإجمالي', type: 'money' }, { key: 'discount', header: 'الخصم', type: 'money' }, { key: 'tax_amount', header: 'الضريبة', type: 'money' },
      { key: 'total', header: 'الصافي', type: 'money' }, { key: 'status', header: 'الحالة', value: (r) => st(SALE_STATUS, r.status) }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('sales_invoices').select('*, branch:branches(name), customer:customers(name), seller:employees!sold_by(full_name)').gte('invoice_date', t.a).lte('invoice_date', t.b).neq('status', 'cancelled').order('invoice_date'); if (c.branch) q = q.eq('branch_id', c.branch); return names(await q.limit(5000)) } },

  { code: 'sales_expenses', title: 'المبيعات والمصروفات وصافي الصندوق', group: 'المبيعات', desc: 'لكل يوم أو شهر: المبيعات والمصروفات والمخصوم منها وصافي النقد',
    kinds: { label: 'العرض', options: [['day', 'يومي'], ['month', 'شهري']] },
    totals: ['invoices', 'sales', 'cash_sales', 'cash_returns', 'exchange_cash', 'collections', 'other_income', 'expenses', 'deducted', 'net_box'],
    cols: SALES_EXP_COLS, colsFor: (k) => (k === 'month' ? [{ key: 'month', header: 'الشهر' }, ...SALES_EXP_COLS.slice(1)] : SALES_EXP_COLS),
    fetch: async (c) => ok(await supabase.rpc('fn_sales_expense_report', { p_from: c.from, p_to: c.to, p_branch: c.branch || null, p_monthly: c.kind === 'month' })) },

  { code: 'returns', title: 'تقرير المرتجعات', group: 'المبيعات', desc: 'مرتجعات المبيعات وأسبابها',
    totals: ['refund_amount'], search: 'اسم العطر أو البائع',
    filter: (r, c) => matchText(c.q, itemsLabel(r.items), r.invoice?.seller?.full_name),
    cols: [{ key: 'return_no', header: 'رقم المرتجع' }, { key: 'return_date', header: 'التاريخ', type: 'datetime' }, { key: 'invoice', header: 'الفاتورة الأصلية', value: (r) => r.invoice?.invoice_no },
      { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name }, { key: 'customer', header: 'العميل', value: (r) => r.customer?.name ?? 'نقدي' },
      { key: 'product', header: 'اسم العطر', value: (r) => itemsLabel(r.items) }, { key: 'seller', header: 'البائع', value: (r) => r.invoice?.seller?.full_name },
      { key: 'reason', header: 'السبب' }, { key: 'refund_amount', header: 'المبلغ المسترد', type: 'money' }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('sales_returns').select('*, invoice:sales_invoices(invoice_no, sold_by, seller:employees!sold_by(full_name)), branch:branches(name), customer:customers(name), items:sales_return_items(product_id,qty, product:products(name))').gte('return_date', t.a).lte('return_date', t.b).eq('status', 'posted').order('return_date'); if (c.branch) q = q.eq('branch_id', c.branch); return names(await q.limit(5000)) } },

  { code: 'exchanges', title: 'تقرير الاستبدالات', group: 'المبيعات', desc: 'الاستبدالات وفروق الأسعار',
    totals: ['returned_total', 'new_total', 'difference'],
    cols: [{ key: 'exchange_no', header: 'رقم الاستبدال' }, { key: 'created_at', header: 'التاريخ', type: 'datetime' }, { key: 'invoice', header: 'الفاتورة الأصلية', value: (r) => r.invoice?.invoice_no },
      { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name }, { key: 'returned_total', header: 'قيمة المرجَع', type: 'money' },
      { key: 'new_total', header: 'قيمة البديل', type: 'money' }, { key: 'difference', header: 'الفرق (+ على العميل)', type: 'money' }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('exchanges').select('*, invoice:sales_invoices!original_invoice_id(invoice_no), branch:branches(name)').gte('created_at', t.a).lte('created_at', t.b).eq('status', 'posted').order('created_at'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q.limit(5000)) } },

  // ───────────── المشتريات ─────────────
  { code: 'purchases', title: 'تقرير المشتريات', group: 'المشتريات', desc: 'فواتير الشراء والمدفوع والمتبقي',
    totals: ['discount', 'tax_amount', 'total', 'paid_amount', 'remaining'],
    cols: [{ key: 'invoice_no', header: 'رقم الفاتورة' }, { key: 'invoice_date', header: 'التاريخ', type: 'date' }, { key: 'supplier', header: 'المورد', value: (r) => r.supplier?.name },
      { key: 'discount', header: 'الخصم', type: 'money' }, { key: 'tax_amount', header: 'الضريبة', type: 'money' }, { key: 'total', header: 'القيمة', type: 'money' },
      { key: 'paid_amount', header: 'المدفوع', type: 'money' }, { key: 'remaining', header: 'المتبقي', type: 'money' }, { key: 'payment_status', header: 'حالة الدفع', value: (r) => st(PAY_STATUS, r.payment_status) }],
    fetch: async (c) => { let q = supabase.from('purchase_invoices').select('*, supplier:suppliers(name)').gte('invoice_date', c.from).lte('invoice_date', c.to).eq('status', 'posted').order('invoice_date'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q.limit(5000)) } },

  { code: 'supplier_statement', title: 'كشف حساب مورد', group: 'المشتريات', desc: 'فواتير ومدفوعات ومرتجعات المورد برصيد جارٍ', needs: ['supplier'], noDates: true, totals: ['debit', 'credit'], lastOf: ['balance'],
    cols: [{ key: 'date', header: 'التاريخ', type: 'date' }, { key: 'desc', header: 'البيان' }, { key: 'debit', header: 'مدين (مشتريات)', type: 'money' }, { key: 'credit', header: 'دائن (مدفوع/مرتجع)', type: 'money' }, { key: 'balance', header: 'الرصيد', type: 'money' }],
    fetch: async (c) => {
      const [s, inv, pay, ret] = await Promise.all([
        supabase.from('suppliers').select('opening_balance').eq('id', c.supplier).single(),
        supabase.from('purchase_invoices').select('invoice_no,invoice_date,total').eq('supplier_id', c.supplier).eq('status', 'posted'),
        supabase.from('supplier_payments').select('paid_at,amount,ref_no').eq('supplier_id', c.supplier),
        supabase.from('purchase_returns').select('return_no,return_date,total').eq('supplier_id', c.supplier).eq('status', 'posted')])
      const ev: any[] = [
        ...(inv.data ?? []).map((r: any) => ({ date: r.invoice_date, desc: `فاتورة ${r.invoice_no}`, debit: Number(r.total), credit: 0 })),
        ...(pay.data ?? []).map((r: any) => ({ date: r.paid_at, desc: `دفعة ${r.ref_no ?? ''}`, debit: 0, credit: Number(r.amount) })),
        ...(ret.data ?? []).map((r: any) => ({ date: r.return_date, desc: `مرتجع ${r.return_no}`, debit: 0, credit: Number(r.total) }))]
      ev.sort((a, b) => String(a.date).localeCompare(String(b.date)))
      let bal = Number(s.data?.opening_balance ?? 0)
      return statementRows(ev, bal, c)
    } },

  { code: 'customer_statement', title: 'كشف حساب عميل', group: 'المبيعات', desc: 'فواتير العميل ومدفوعاته برصيد جارٍ', needs: ['customer'], noDates: true, totals: ['debit', 'credit'], lastOf: ['balance'],
    cols: [{ key: 'date', header: 'التاريخ', type: 'date' }, { key: 'desc', header: 'البيان' }, { key: 'debit', header: 'مدين (فواتير)', type: 'money' }, { key: 'credit', header: 'دائن (مدفوع)', type: 'money' }, { key: 'balance', header: 'الرصيد المستحق', type: 'money' }],
    fetch: async (c) => {
      const [cu, inv, pay] = await Promise.all([
        supabase.from('customers').select('opening_balance').eq('id', c.customer).single(),
        supabase.from('sales_invoices').select('invoice_no,invoice_date,total,pays:sales_payments(amount)').eq('customer_id', c.customer).neq('status', 'cancelled'),
        supabase.from('customer_payments').select('paid_at,amount').eq('customer_id', c.customer)])
      const ev: any[] = []
      ;(inv.data ?? []).forEach((r: any) => {
        ev.push({ date: omanDay(r.invoice_date), desc: `فاتورة ${r.invoice_no}`, debit: Number(r.total), credit: 0 })
        const paid = (r.pays ?? []).reduce((s: number, p: any) => s + Number(p.amount), 0)
        if (paid > 0) ev.push({ date: omanDay(r.invoice_date), desc: `مدفوع عند البيع ${r.invoice_no}`, debit: 0, credit: paid })
      })
      ;(pay.data ?? []).forEach((r: any) => ev.push({ date: r.paid_at, desc: 'تحصيل', debit: 0, credit: Number(r.amount) }))
      ev.sort((a, b) => String(a.date).localeCompare(String(b.date)))
      let bal = Number(cu.data?.opening_balance ?? 0)
      return statementRows(ev, bal, c)
    } },

  // ───────────── المخزون ─────────────
  { code: 'inventory', title: 'تقرير المخزون', group: 'المخزون', desc: 'الأرصدة الحالية وقيمتها', noDates: true,
    totals: ['qty_on_hand', 'stock_value'],
    cols: [{ key: 'branch_name', header: 'الموقع' }, { key: 'product_name', header: 'المنتج' }, { key: 'barcode', header: 'الباركود' }, { key: 'qty_on_hand', header: 'الكمية', type: 'num' },
      { key: 'qty_reserved', header: 'محجوزة', type: 'num' }, { key: 'avg_cost', header: 'التكلفة', type: 'money', cost: true }, { key: 'stock_value', header: 'القيمة', type: 'money', cost: true },
      { key: 'state', header: 'الحالة', value: (r) => (r.is_out ? 'نافد' : r.is_low ? 'منخفض' : 'جيد') }],
    fetch: async (c) => { let q = supabase.from('v_stock_status').select('*').order('product_name'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q.limit(5000)) } },

  { code: 'lots', title: 'تقرير دفعات التسعيرة', group: 'المخزون', desc: 'المخزون موزعاً حسب سعر الشراء لكل منتج', noDates: true,
    totals: ['qty_on_hand', 'value'],
    cols: [{ key: 'branch', header: 'الموقع', value: (r) => r.branch?.name }, { key: 'product', header: 'المنتج', value: (r) => r.product?.name }, { key: 'purchase_price', header: 'سعر الشراء', type: 'money' },
      { key: 'unit_cost', header: 'التكلفة الفعلية', type: 'money' }, { key: 'qty_on_hand', header: 'الكمية', type: 'num' }, { key: 'value', header: 'القيمة', type: 'money', value: (r) => Number(r.qty_on_hand) * Number(r.unit_cost) },
      { key: 'retail_price', header: 'سعر البيع', type: 'money', value: (r) => r.retail_price ?? r.product?.retail_price }, { key: 'first_received_at', header: 'أول توريد', type: 'date' }],
    fetch: async (c) => { let q = supabase.from('stock_layers').select('*, product:products(name,retail_price), branch:branches(name)').gt('qty_on_hand', 0).order('product_id'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q.limit(5000)).map((r: any) => ({ ...r, value: Number(r.qty_on_hand) * Number(r.unit_cost) })) } },

  { code: 'movements', title: 'تقرير حركة المخزون', group: 'المخزون', desc: 'كل حركات الوارد والصادر',
    totals: ['qty_in', 'qty_out'], search: 'اسم المنتج',
    filter: (r, c) => matchText(c.q, r.product?.name),
    cols: [{ key: 'created_at', header: 'الوقت', type: 'datetime' }, { key: 'branch', header: 'الموقع', value: (r) => r.branch?.name }, { key: 'product', header: 'المنتج', value: (r) => r.product?.name },
      { key: 'movement_type', header: 'النوع', value: (r) => MOVEMENT_TYPE[r.movement_type] ?? r.movement_type }, { key: 'qty_in', header: 'وارد', type: 'num' }, { key: 'qty_out', header: 'صادر', type: 'num' }, { key: 'unit_cost', header: 'التكلفة', type: 'money', cost: true }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('stock_movements').select('id,branch_id,product_id,movement_type,qty_in,qty_out,ref_type,ref_id,note,created_at,created_by,layer_id,lot_price, branch:branches(name), product:products(name)').gte('created_at', t.a).lte('created_at', t.b).order('created_at'); if (c.branch) q = q.eq('branch_id', c.branch)
      const rows = ok(await q.limit(5000)); const costs = await fetchCosts('stock_movements', rows.map((r: any) => r.id))
      return rows.map((r: any) => ({ ...r, unit_cost: costs[r.id] })) } },

  { code: 'transfers', title: 'تقرير تحويلات البضاعة', group: 'المخزون', desc: 'التحويلات بين المخزن والفروع',
    totals: ['total_wholesale_value'],
    cols: [{ key: 'transfer_no', header: 'رقم التحويل' }, { key: 'transfer_date', header: 'التاريخ', type: 'date' }, { key: 'from', header: 'من', value: (r) => r.from_b?.name }, { key: 'to', header: 'إلى', value: (r) => r.to_b?.name },
      { key: 'total_wholesale_value', header: 'القيمة (جملة)', type: 'money' }, { key: 'status', header: 'الحالة', value: (r) => st(TRANSFER_STATUS, r.status) }],
    fetch: async (c) => { let q = supabase.from('stock_transfers').select('*, from_b:branches!from_branch_id(name), to_b:branches!to_branch_id(name)').gte('transfer_date', c.from).lte('transfer_date', c.to).neq('status', 'cancelled').order('transfer_date'); if (c.branch) q = q.or(`from_branch_id.eq.${c.branch},to_branch_id.eq.${c.branch}`); return ok(await q.limit(5000)) } },

  { code: 'requests', title: 'تقرير طلبات الفروع', group: 'المخزون', desc: 'طلبات البضاعة وحالاتها ومن اعتمدها',
    kinds: { label: 'حالة الطلب', options: [['', 'كل الحالات'], ...Object.entries(REQUEST_STATUS).map(([k, v]) => [k, v[0]] as [string, string])] },
    filter: (r, c) => !c.kind || r.status === c.kind,
    cols: [{ key: 'request_no', header: 'رقم الطلب' }, { key: 'created_at', header: 'التاريخ', type: 'datetime' }, { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name }, { key: 'items', header: 'الأصناف', type: 'num', value: (r) => r.items?.length ?? 0 },
      { key: 'status', header: 'الحالة', value: (r) => st(REQUEST_STATUS, r.status) }, { key: 'creator', header: 'أنشأه', value: (r) => r.creator?.full_name }, { key: 'approver', header: 'اعتمده', value: (r) => r.approver?.full_name }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('stock_requests').select('*, branch:branches(name), items:stock_request_items(id), creator:profiles!created_by(full_name), approver:profiles!approved_by(full_name)').gte('created_at', t.a).lte('created_at', t.b).order('created_at'); if (c.branch) q = q.eq('branch_id', c.branch); return withNames(ok(await q.limit(5000)) as any[], { creator: 'created_by', approver: 'approved_by' }) } },

  { code: 'request_items', title: 'طلبات البضاعة الواردة للمخزن الرئيسي (تفصيلي)', group: 'المخزون', desc: 'كل صنف طلبه كل فرع أو بوث: المطلوب والمتوفر والمعتمد والمرفوض — للمراجعة والطباعة',
    totals: ['qty_requested', 'qty_approved', 'qty_rejected'],
    cols: [{ key: 'request_no', header: 'رقم الطلب', value: (r) => r.req?.request_no }, { key: 'created_at', header: 'التاريخ', type: 'datetime', value: (r) => r.req?.created_at },
      { key: 'branch', header: 'الفرع / البوث', value: (r) => r.req?.branch?.name }, { key: 'product', header: 'المنتج', value: (r) => r.product?.name },
      { key: 'qty_requested', header: 'المطلوب', type: 'num' }, { key: 'qty_available', header: 'المتوفر عند الاعتماد', type: 'num' },
      { key: 'qty_approved', header: 'المعتمد', type: 'num' }, { key: 'qty_rejected', header: 'المرفوض', type: 'num', value: (r) => (r.qty_approved == null || r.qty_requested == null ? null : Number(r.qty_requested) - Number(r.qty_approved)) },
      { key: 'decision', header: 'القرار', value: (r) => ({ approved: 'مقبول', partial: 'مقبول جزئياً', rejected: 'مرفوض' } as Record<string, string>)[r.decision] ?? 'بانتظار الاعتماد' },
      { key: 'status', header: 'حالة الطلب', value: (r) => REQUEST_STATUS[r.req?.status]?.[0] ?? r.req?.status }, { key: 'note', header: 'ملاحظة' }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('stock_request_items').select('id,product_id,qty_requested,qty_approved,qty_available,decision,note, product:products(name), req:stock_requests!inner(request_no,created_at,status,branch_id,branch:branches(name))').gte('req.created_at', t.a).lte('req.created_at', t.b); if (c.branch) q = q.eq('req.branch_id', c.branch)
      return ok(await q.limit(5000)).map((r: any) => ({ ...r, qty_rejected: r.qty_approved == null || r.qty_requested == null ? 0 : Number(r.qty_requested) - Number(r.qty_approved) })).sort((x: any, y: any) => String(x.req?.created_at).localeCompare(String(y.req?.created_at))) } },

  { code: 'gifts', title: 'تقرير الهدايا', group: 'المخزون', desc: 'الهدايا المصروفة لكل فرع وبوث ومهرجان',
    totals: ['qty', 'value'], search: 'اسم المنتج',
    filter: (r, c) => matchText(c.q, r.product?.name),
    cols: [{ key: 'gift_no', header: 'الرقم' }, { key: 'issued_at', header: 'التاريخ', type: 'datetime' }, { key: 'branch', header: 'الفرع / البوث', value: (r) => r.branch?.name },
      { key: 'product', header: 'المنتج', value: (r) => r.product?.name }, { key: 'qty', header: 'العدد', type: 'num' }, { key: 'recipient_name', header: 'المستلم' },
      { key: 'recipient_phone', header: 'الجوال' }, { key: 'issuer', header: 'صرفها', value: (r) => r.issuer?.full_name }, { key: 'value', header: 'القيمة (تكلفة)', type: 'money', cost: true }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('gift_issues').select('id,gift_no,branch_id,product_id,qty,recipient_name,recipient_phone,issued_at,issued_by, branch:branches(name), product:products(name), issuer:profiles!issued_by(full_name)').gte('issued_at', t.a).lte('issued_at', t.b).order('issued_at'); if (c.branch) q = q.eq('branch_id', c.branch)
      const rows = await withNames(ok(await q.limit(5000)) as any[], { issuer: 'issued_by' }); const costs = await fetchCosts('gift_issues', rows.map((r: any) => r.id))
      return rows.map((r: any) => ({ ...r, value: costs[r.id] == null ? null : Number(r.qty) * costs[r.id] })) } },

  { code: 'counts', title: 'تقرير الجرد', group: 'المخزون', desc: 'فروقات الجرد المعتمدة',
    totals: ['diff_qty', 'diff_value'],
    cols: [{ key: 'count_no', header: 'رقم الجرد', value: (r) => r.count?.count_no }, { key: 'branch', header: 'الموقع', value: (r) => r.count?.branch?.name }, { key: 'product', header: 'المنتج', value: (r) => r.product?.name },
      { key: 'system_qty', header: 'النظام', type: 'num' }, { key: 'actual_qty', header: 'الفعلي', type: 'num' }, { key: 'diff_qty', header: 'الفرق', type: 'num' }, { key: 'diff_value', header: 'قيمة الفرق', type: 'money' }, { key: 'reason', header: 'السبب' }],
    fetch: async (c) => { const t = ts(c); let q = supabase.from('stock_count_items').select('*, product:products(name), count:stock_counts!inner(count_no,branch_id,status,approved_at,branch:branches(name))').eq('count.status', 'approved').gte('count.approved_at', t.a).lte('count.approved_at', t.b).neq('diff_qty', 0); if (c.branch) q = q.eq('count.branch_id', c.branch); return ok(await q.limit(5000)) } },

  { code: 'damaged', title: 'تقرير التالف والفاقد', group: 'المخزون', desc: 'مصروفات البضاعة: تالف، تستر، مسروق، وغيرها',
    totals: ['qty', 'total_value'], search: 'اسم المنتج',
    filter: (r, c) => matchText(c.q, r.product?.name),
    cols: [{ key: 'damaged_at', header: 'التاريخ', type: 'date' }, { key: 'branch', header: 'الموقع', value: (r) => r.branch?.name }, { key: 'product', header: 'المنتج', value: (r) => r.product?.name },
      { key: 'loss_type', header: 'النوع', value: (r) => ({ damaged: 'تالف', tester: 'تستر', stolen: 'مسروق / مفقود', other: 'أخرى' } as Record<string, string>)[r.loss_type] ?? r.loss_type },
      { key: 'qty', header: 'الكمية', type: 'num' }, { key: 'reason', header: 'السبب' }, { key: 'source_type', header: 'المصدر', value: (r) => st(DAMAGE_SOURCE, r.source_type) }, { key: 'total_value', header: 'القيمة', type: 'money', cost: true }],
    fetch: async (c) => { let q = supabase.from('damaged_items').select('id,branch_id,product_id,qty,reason,loss_type,source_type,damaged_at, branch:branches(name), product:products(name)').gte('damaged_at', c.from).lte('damaged_at', c.to).order('damaged_at'); if (c.branch) q = q.eq('branch_id', c.branch)
      const rows = ok(await q.limit(5000)); const costs = await fetchCosts('damaged_items', rows.map((r: any) => r.id))
      return rows.map((r: any) => ({ ...r, total_value: costs[r.id] == null ? null : Number(r.qty) * costs[r.id] })) } },

  // ───────────── المالية ─────────────
  { code: 'expenses', title: 'تقرير المصروفات', group: 'المالية', desc: 'المصروفات حسب النوع والفرع',
    totals: ['amount'], search: 'اسم المصروف',
    filter: (r, c) => matchText(c.q, r.category?.name, r.description),
    cols: [{ key: 'expense_date', header: 'التاريخ', type: 'date' }, { key: 'category', header: 'النوع', value: (r) => r.category?.name }, { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name },
      { key: 'method', header: 'الطريقة', value: (r) => r.method?.name }, { key: 'description', header: 'الوصف' }, { key: 'amount', header: 'المبلغ', type: 'money' }],
    fetch: async (c) => { let q = supabase.from('expenses').select('*, category:expense_categories(name), branch:branches(name), method:payment_methods(name)').gte('expense_date', c.from).lte('expense_date', c.to).eq('status', 'posted').order('expense_date'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q.limit(5000)) } },

  { code: 'tax', title: 'التقرير الضريبي', group: 'المالية', desc: 'ملخص الضريبة المستحقة لكل فرع (المبيعات والمشتريات معاً)',
    totals: ['sales_tax', 'returns_tax', 'purchases_tax', 'net_tax'],
    cols: [{ key: 'branch', header: 'الفرع' }, { key: 'sales_tax', header: 'ضريبة المبيعات', type: 'money' }, { key: 'returns_tax', header: 'ضريبة المرتجعات', type: 'money' },
      { key: 'purchases_tax', header: 'ضريبة المشتريات', type: 'money' }, { key: 'net_tax', header: 'الصافي المستحق', type: 'money' }],
    fetch: async (c) => {
      const t = ts(c); const names = await branchNames()
      const [s, p, r] = await Promise.all([
        supabase.from('sales_invoices').select('branch_id,tax_amount').gte('invoice_date', t.a).lte('invoice_date', t.b).neq('status', 'cancelled'),
        supabase.from('purchase_invoices').select('branch_id,tax_amount').gte('invoice_date', c.from).lte('invoice_date', c.to).eq('status', 'posted'),
        supabase.from('sales_return_items').select('refund_amount, item:sales_invoice_items(tax_rate), ret:sales_returns!inner(branch_id,return_date,status)').eq('ret.status', 'posted').gte('ret.return_date', t.a).lte('ret.return_date', t.b)])
      const m = new Map<string, any>()
      const row = (id: string) => { if (!m.has(id)) m.set(id, { branch: names.get(id) ?? '—', branch_id: id, sales_tax: 0, returns_tax: 0, purchases_tax: 0 }); return m.get(id) }
      ;(s.data ?? []).forEach((x: any) => (row(x.branch_id).sales_tax += Number(x.tax_amount)))
      ;(p.data ?? []).forEach((x: any) => (row(x.branch_id).purchases_tax += Number(x.tax_amount)))
      ;(r.data ?? []).forEach((x: any) => { const rate = Number(x.item?.tax_rate ?? 0); row(x.ret.branch_id).returns_tax += Number(x.refund_amount) - Number(x.refund_amount) / (1 + rate / 100) })
      return [...m.values()].filter((x) => !c.branch || x.branch_id === c.branch).map((x) => ({ ...x, net_tax: x.sales_tax - x.returns_tax - x.purchases_tax }))
    } },

  { code: 'tax_sales', title: 'التقرير الضريبي — المبيعات', group: 'المالية', desc: 'ضريبة فواتير البيع ومرتجعاتها كل مستند على حدة',
    totals: ['base', 'tax'], search: 'رقم المستند أو العميل',
    filter: (r, c) => matchText(c.q, r.doc_no, r.party),
    cols: [{ key: 'doc_no', header: 'رقم المستند' }, { key: 'date', header: 'التاريخ', type: 'datetime' }, { key: 'doc_type', header: 'النوع' }, { key: 'branch', header: 'الفرع' }, { key: 'party', header: 'العميل' },
      { key: 'base', header: 'القيمة قبل الضريبة', type: 'money' }, { key: 'tax', header: 'الضريبة', type: 'money' }],
    fetch: async (c) => {
      const t = ts(c)
      let qi = supabase.from('sales_invoices').select('invoice_no,invoice_date,total,tax_amount,branch_id, branch:branches(name), customer:customers(name)').gte('invoice_date', t.a).lte('invoice_date', t.b).neq('status', 'cancelled').order('invoice_date')
      let qr = supabase.from('sales_return_items').select('refund_amount, item:sales_invoice_items(tax_rate), ret:sales_returns!inner(id,return_no,return_date,status,branch_id,branch:branches(name),customer:customers(name))').eq('ret.status', 'posted').gte('ret.return_date', t.a).lte('ret.return_date', t.b)
      if (c.branch) { qi = qi.eq('branch_id', c.branch); qr = qr.eq('ret.branch_id', c.branch) }
      const [inv, rit] = await Promise.all([qi.limit(5000), qr.limit(5000)])
      const out: any[] = ok(inv).map((r: any) => ({ doc_no: r.invoice_no, date: r.invoice_date, doc_type: 'فاتورة بيع', branch: r.branch?.name, party: r.customer?.name ?? 'نقدي', base: Number(r.total) - Number(r.tax_amount), tax: Number(r.tax_amount) }))
      const rm = new Map<string, any>()
      ok(rit).forEach((x: any) => {
        const rate = Number(x.item?.tax_rate ?? 0); const gross = Number(x.refund_amount); const tax = gross - gross / (1 + rate / 100)
        const a = rm.get(x.ret.id) ?? { doc_no: x.ret.return_no, date: x.ret.return_date, doc_type: 'مرتجع', branch: x.ret.branch?.name, party: x.ret.customer?.name ?? 'نقدي', base: 0, tax: 0 }
        a.base -= gross - tax; a.tax -= tax; rm.set(x.ret.id, a)
      })
      return [...out, ...rm.values()].sort((a, b) => String(a.date).localeCompare(String(b.date)))
    } },

  { code: 'tax_purchases', title: 'التقرير الضريبي — المشتريات', group: 'المالية', desc: 'ضريبة فواتير الشراء كل فاتورة على حدة',
    totals: ['base', 'tax', 'total'], search: 'رقم الفاتورة أو المورد',
    filter: (r, c) => matchText(c.q, r.invoice_no, r.supplier?.name),
    cols: [{ key: 'invoice_no', header: 'رقم الفاتورة' }, { key: 'invoice_date', header: 'التاريخ', type: 'date' }, { key: 'supplier', header: 'المورد', value: (r) => r.supplier?.name },
      { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name }, { key: 'base', header: 'القيمة قبل الضريبة', type: 'money' }, { key: 'tax', header: 'الضريبة', type: 'money' }, { key: 'total', header: 'الإجمالي', type: 'money' }],
    fetch: async (c) => { let q = supabase.from('purchase_invoices').select('invoice_no,invoice_date,total,tax_amount, supplier:suppliers(name), branch:branches(name)').gte('invoice_date', c.from).lte('invoice_date', c.to).eq('status', 'posted').order('invoice_date'); if (c.branch) q = q.eq('branch_id', c.branch)
      return ok(await q.limit(5000)).map((r: any) => ({ ...r, tax: Number(r.tax_amount), total: Number(r.total), base: Number(r.total) - Number(r.tax_amount) })) } },

  { code: 'pnl', profit: true, title: 'تقرير الأرباح والخسائر', group: 'المالية', desc: 'أداء كل فرع (مجمّع على الفترة)',
    kinds: { label: 'الأرباح / الخسائر', options: [['', 'الأرباح والخسائر'], ['profit', 'الأرباح فقط'], ['loss', 'الخسائر فقط']] },
    filter: (r, c) => (c.kind === 'profit' ? Number(r.net_profit) > 0 : c.kind === 'loss' ? Number(r.net_profit) < 0 : true),
    totals: ['gross_sales', 'discounts', 'returns_value', 'net_sales', 'cogs', 'gross_profit', 'total_expenses', 'other_income', 'net_profit'],
    cols: [{ key: 'branch', header: 'الفرع' }, { key: 'gross_sales', header: 'المبيعات', type: 'money' }, { key: 'discounts', header: 'الخصومات', type: 'money' }, { key: 'returns_value', header: 'المرتجعات', type: 'money' },
      { key: 'net_sales', header: 'صافي المبيعات', type: 'money' }, { key: 'cogs', header: 'تكلفة المباع', type: 'money' }, { key: 'gross_profit', header: 'الربح الإجمالي', type: 'money' },
      { key: 'total_expenses', header: 'المصروفات', type: 'money' }, { key: 'other_income', header: 'إيرادات أخرى', type: 'money' }, { key: 'net_profit', header: 'صافي الربح', type: 'money' }],
    fetch: async (c) => {
      const names = await branchNames()
      const ids = c.branch ? [c.branch] : [...names.keys()]
      const out: any[] = []
      for (const id of ids) {
        const rows = ok(await supabase.rpc('fn_income_statement', { p_from: c.from, p_to: c.to, p_branch: id }))
        const by = (p: string) => rows.filter((r: any) => r.account_code.startsWith(p)).reduce((s: number, r: any) => s + Number(r.amount), 0)
        const gross = by('4101'), disc = -by('4103'), ret = -by('4102'), net = by('41'), cogs = by('5'), exp = by('6'), oth = by('42')
        if (![gross, disc, ret, cogs, exp, oth].some(Boolean)) continue
        out.push({ branch: names.get(id) ?? '—', gross_sales: gross, discounts: disc, returns_value: ret, net_sales: net, cogs, gross_profit: net - cogs, total_expenses: exp, other_income: oth, net_profit: net - cogs - exp + oth })
      }
      return out
    } },

  { code: 'branch_performance', title: 'تقرير أداء الفروع', group: 'المالية', desc: 'مقارنة الفروع: مبيعات، فواتير، متوسط الفاتورة',
    totals: ['invoices', 'total'],
    cols: [{ key: 'branch', header: 'الفرع' }, { key: 'invoices', header: 'عدد الفواتير', type: 'num' }, { key: 'total', header: 'إجمالي المبيعات', type: 'money' }, { key: 'avg', header: 'متوسط الفاتورة', type: 'money' }, { key: 'share', header: 'الحصة %', type: 'num' }],
    fetch: async (c) => {
      const names = await branchNames()
      const rows = ok(await supabase.from('v_sales_daily').select('*').gte('day', c.from).lte('day', c.to))
      const m = new Map<string, any>(); rows.forEach((r: any) => { const a = m.get(r.branch_id) ?? { branch: names.get(r.branch_id) ?? '—', invoices: 0, total: 0 }; a.invoices += Number(r.invoices_count); a.total += Number(r.total); m.set(r.branch_id, a) })
      const all = [...m.values()]; const tot = sumBy(all, 'total') || 1
      return all.map((a) => ({ ...a, avg: a.invoices ? a.total / a.invoices : 0, share: Math.round((a.total / tot) * 1000) / 10 }))
    } },

  { code: 'branch_statement', title: 'كشف حساب الفرع', group: 'المالية', desc: 'الحساب الجاري للفرع مع الإدارة', needs: ['branch'], totals: ['debit', 'credit'], lastOf: ['balance'],
    cols: [{ key: 'entry_date', header: 'التاريخ', type: 'date' }, { key: 'desc', header: 'البيان' }, { key: 'debit', header: 'عليه', type: 'money' }, { key: 'credit', header: 'له', type: 'money' }, { key: 'balance', header: 'الرصيد', type: 'money' }],
    fetch: async (c) => {
      const rows = ok(await supabase.from('branch_ledger').select('*').eq('branch_id', c.branch).order('entry_date').order('id'))
      const label: any = { goods_received: 'بضاعة مستلمة', goods_returned: 'بضاعة مرتجعة', settlement: 'تسوية', adjustment: 'تعديل' }
      let bal = 0
      return rows.map((r: any) => ({ ...r, desc: label[r.entry_type], balance: (bal += Number(r.debit) - Number(r.credit)) })).filter((r: any) => r.entry_date >= c.from && r.entry_date <= c.to)
    } },

  // ───────────── الموظفون ─────────────
  { code: 'employees', title: 'تقرير الموظفين', group: 'الموظفون', desc: 'ملخص مبيعات كل موظف، أو كشف مستقل بفواتير البيع / الاستبدال / المرتجع',
    search: 'اسم الموظف',
    kinds: { label: 'نوع الكشف', options: [['summary', 'ملخص الموظفين'], ['sales', 'فواتير البيع'], ['exchanges', 'الاستبدال'], ['returns', 'المرتجع']] },
    filter: (r, c) => matchText(c.q, r.employee),
    cols: EMP_COLS.summary,
    colsFor: (k) => EMP_COLS[k] ?? EMP_COLS.summary,
    totalsFor: (k) => EMP_TOTALS[k] ?? EMP_TOTALS.summary,
    totals: EMP_TOTALS.summary,
    fetch: async (c) => {
      const t = ts(c); const kind = c.kind || 'summary'
      const NA = 'غير محدد'
      const seller = 'seller:employees!sold_by(full_name)'
      const invQ = () => { let q = supabase.from('sales_invoices').select(`id,invoice_no,invoice_date,total,status,branch_id,sold_by, branch:branches(name), customer:customers(name), ${seller}`).gte('invoice_date', t.a).lte('invoice_date', t.b).neq('status', 'cancelled').order('invoice_date'); if (c.branch) q = q.eq('branch_id', c.branch); return q.limit(5000) }
      const retQ = () => { let q = supabase.from('sales_returns').select(`id,return_no,return_date,refund_amount,branch_id, branch:branches(name), invoice:sales_invoices(invoice_no, sold_by, ${seller}), items:sales_return_items(product_id,qty, product:products(name))`).gte('return_date', t.a).lte('return_date', t.b).eq('status', 'posted').order('return_date'); if (c.branch) q = q.eq('branch_id', c.branch); return q.limit(5000) }
      const exQ = () => { let q = supabase.from('exchanges').select(`id,exchange_no,created_at,returned_total,new_total,difference,branch_id, branch:branches(name), invoice:sales_invoices!original_invoice_id(invoice_no, sold_by, ${seller})`).gte('created_at', t.a).lte('created_at', t.b).eq('status', 'posted').order('created_at'); if (c.branch) q = q.eq('branch_id', c.branch); return q.limit(5000) }
      const sellerOf = (r: any) => r.seller?.full_name ?? r.invoice?.seller?.full_name ?? NA

      if (kind === 'sales') return (await names(await invQ())).map((r: any) => ({ doc_no: r.invoice_no, date: r.invoice_date, employee: sellerOf(r), branch: r.branch?.name, customer: r.customer?.name ?? 'نقدي', amount: Number(r.total), status: st(SALE_STATUS, r.status) }))
      if (kind === 'returns') return (await names(await retQ())).map((r: any) => ({ doc_no: r.return_no, date: r.return_date, employee: sellerOf(r), branch: r.branch?.name, ref_no: r.invoice?.invoice_no, items: itemsLabel(r.items), amount: Number(r.refund_amount) }))
      if (kind === 'exchanges') return (await names(await exQ())).map((r: any) => ({ doc_no: r.exchange_no, date: r.created_at, employee: sellerOf(r), branch: r.branch?.name, ref_no: r.invoice?.invoice_no, returned_total: Number(r.returned_total), new_total: Number(r.new_total), difference: Number(r.difference) }))

      // ملخص: لكل موظف وفرع — البيع والمرتجع والاستبدال مستقلة
      const [inv, ret, ex] = await Promise.all([invQ().then(names), retQ().then(names), exQ().then(names)])
      const m = new Map<string, any>()
      const row = (r: any) => { const k = `${sellerOf(r)}|${r.branch_id}`; if (!m.has(k)) m.set(k, { employee: sellerOf(r), branch: r.branch?.name ?? '—', invoices: 0, total: 0, returns_count: 0, returns_total: 0, exchanges_count: 0, exchanges_diff: 0 }); return m.get(k) }
      inv.forEach((r: any) => { const a = row(r); a.invoices += 1; a.total += Number(r.total) })
      ret.forEach((r: any) => { const a = row(r); a.returns_count += 1; a.returns_total += Number(r.refund_amount) })
      ex.forEach((r: any) => { const a = row(r); a.exchanges_count += 1; a.exchanges_diff += Number(r.difference) })
      return [...m.values()].sort((x, y) => y.total - x.total)
    } },

  { code: 'commissions', title: 'تقرير العمولات', group: 'الموظفون', desc: 'عمولات موظفي المبيعات حسب الفترات',
    totals: ['total_sales', 'eligible_sales', 'amount'], search: 'اسم الموظف',
    filter: (r, c) => matchText(c.q, r.employee?.full_name),
    cols: [{ key: 'period', header: 'الفترة', value: (r) => `${r.period?.month}/${r.period?.year}` }, { key: 'employee', header: 'الموظف', value: (r) => r.employee?.full_name }, { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name },
      { key: 'total_sales', header: 'إجمالي مبيعاته', type: 'money' }, { key: 'eligible_sales', header: 'المحتسب', type: 'money' }, { key: 'rate', header: 'النسبة %', type: 'num' }, { key: 'amount', header: 'العمولة', type: 'money' }, { key: 'status', header: 'الحالة', value: (r) => st(COMMISSION_STATUS, r.status) }],
    fetch: async (c) => {
      let q = supabase.from('commissions').select('*, period:payroll_periods(year,month), employee:employees(full_name), branch:branches(name)'); if (c.branch) q = q.eq('branch_id', c.branch)
      const f = c.from.slice(0, 7), t = c.to.slice(0, 7)
      return (await names(await q)).filter((r: any) => { const k = `${r.period.year}-${String(r.period.month).padStart(2, '0')}`; return k >= f && k <= t })
    } },

  { code: 'payroll', title: 'تقرير الرواتب', group: 'الموظفون', desc: 'كشوف الرواتب حسب الفترات',
    totals: ['base_salary', 'commission_amount', 'bonuses', 'deductions', 'advances', 'net_salary'], search: 'اسم الموظف',
    filter: (r, c) => matchText(c.q, r.employee?.full_name),
    cols: [{ key: 'period', header: 'الفترة', value: (r) => `${r.period?.month}/${r.period?.year}` }, { key: 'employee', header: 'الموظف', value: (r) => r.employee?.full_name }, { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name },
      { key: 'base_salary', header: 'الأساسي', type: 'money' }, { key: 'commission_amount', header: 'العمولة', type: 'money' }, { key: 'bonuses', header: 'مكافآت', type: 'money' },
      { key: 'deductions', header: 'خصومات', type: 'money' }, { key: 'advances', header: 'سلف', type: 'money' }, { key: 'net_salary', header: 'الصافي', type: 'money' }, { key: 'status', header: 'الحالة', value: (r) => st(PAYROLL_STATUS, r.status) }],
    fetch: async (c) => {
      let q = supabase.from('payrolls').select('*, period:payroll_periods(year,month), employee:employees(full_name), branch:branches(name)'); if (c.branch) q = q.eq('branch_id', c.branch)
      const f = c.from.slice(0, 7), t = c.to.slice(0, 7)
      return (await names(await q)).filter((r: any) => { const k = `${r.period.year}-${String(r.period.month).padStart(2, '0')}`; return k >= f && k <= t })
    } },

  // ───────────── المالية (تصحيح 08) ─────────────
  { code: 'vouchers', title: 'تقرير سندات القبض والصرف', group: 'المالية', desc: 'كل السندات المرحّلة خلال الفترة',
    totals: ['receipt', 'payment'], search: 'اسم الطرف أو رقم السند',
    kinds: { label: 'النوع', options: [['', 'قبض وصرف'], ['receipt', 'قبض فقط'], ['payment', 'صرف فقط']] },
    filter: (r, c) => (!c.kind || r.voucher_type === c.kind) && matchText(c.q, partyOf(r), r.voucher_no, r.description),
    cols: [{ key: 'voucher_no', header: 'رقم السند' }, { key: 'voucher_date', header: 'التاريخ', type: 'date' }, { key: 'type', header: 'النوع', value: (r) => (r.voucher_type === 'receipt' ? 'قبض' : 'صرف') },
      { key: 'party', header: 'الطرف', value: partyOf },
      { key: 'method', header: 'طريقة الدفع', value: (r) => r.method?.name }, { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name },
      { key: 'receipt', header: 'مقبوض', type: 'money' }, { key: 'payment', header: 'مصروف', type: 'money' }, { key: 'description', header: 'البيان' }],
    fetch: async (c) => { let q = supabase.from('vouchers').select('*, branch:branches(name), method:payment_methods(name), customer:customers(name), supplier:suppliers(name), employee:employees(full_name), account:accounts!counter_account_id(code,name)').eq('status', 'posted').gte('voucher_date', c.from).lte('voucher_date', c.to).order('voucher_date'); if (c.branch) q = q.eq('branch_id', c.branch)
      return (await names(await q.limit(5000))).map((r: any) => ({ ...r, receipt: r.voucher_type === 'receipt' ? Number(r.amount) : 0, payment: r.voucher_type === 'payment' ? Number(r.amount) : 0 })) } },

  { code: 'cheques', title: 'تقرير الشيكات', group: 'المالية', desc: 'الشيكات الواردة والصادرة حسب تاريخ الاستحقاق',
    totals: ['amount'], search: 'رقم الشيك',
    filter: (r, c) => matchText(c.q, r.cheque_no),
    cols: [{ key: 'cheque_no', header: 'رقم الشيك' }, { key: 'direction', header: 'النوع', value: (r) => (r.direction === 'in' ? 'وارد' : 'صادر') }, { key: 'bank_name', header: 'البنك' },
      { key: 'party', header: 'الطرف / المستلم', value: (r) => { const base = r.customer?.name ?? r.supplier?.name ?? (r.account ? `${r.account.code} — ${r.account.name}` : ''); return r.payee_name ? (base ? `${r.payee_name} (${base})` : r.payee_name) : base } },
      { key: 'due_date', header: 'الاستحقاق', type: 'date' }, { key: 'status', header: 'الحالة', value: (r) => ({ pending: 'قيد التحصيل', collected: 'تم', bounced: 'مرتد', cancelled: 'ملغى' } as Record<string, string>)[r.status] },
      { key: 'branch', header: 'الفرع', value: (r) => r.branch?.name }, { key: 'amount', header: 'المبلغ', type: 'money' }],
    fetch: async (c) => { let q = supabase.from('cheques').select('*, branch:branches(name), customer:customers(name), supplier:suppliers(name), account:accounts!counter_account_id(code,name)').gte('due_date', c.from).lte('due_date', c.to).order('due_date'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q.limit(5000)) } },

  { code: 'fixed_assets', title: 'سجل الأصول الثابتة', group: 'المالية', desc: 'التكلفة ومجمع الإهلاك والقيمة الدفترية لكل أصل', noDates: true,
    totals: ['cost', 'accumulated', 'book_value'],
    cols: [{ key: 'asset_no', header: 'الرقم' }, { key: 'name', header: 'الأصل' }, { key: 'category_name', header: 'الفئة' }, { key: 'branch_name', header: 'الفرع' },
      { key: 'acquisition_date', header: 'تاريخ الاقتناء', type: 'date' }, { key: 'cost', header: 'التكلفة', type: 'money' }, { key: 'accumulated', header: 'مجمع الإهلاك', type: 'money' },
      { key: 'book_value', header: 'القيمة الدفترية', type: 'money' }, { key: 'status', header: 'الحالة', value: (r) => ({ active: 'قيد الاستخدام', fully_depreciated: 'مُهلَك بالكامل', disposed: 'مُستبعَد' } as Record<string, string>)[r.status] }],
    fetch: async (c) => { let q = supabase.from('v_fixed_assets').select('*').order('asset_no'); if (c.branch) q = q.eq('branch_id', c.branch); return ok(await q) } },
]

export const REPORT_GROUPS = ['المبيعات', 'المشتريات', 'المخزون', 'المالية', 'الموظفون']
