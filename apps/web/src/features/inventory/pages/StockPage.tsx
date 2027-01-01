import { Qty } from '@/components/shared/Qty'
import { qtySum, useWeights } from '@/hooks/useWeights'
import { useEffect, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { Boxes, Layers, Coins, AlertTriangle, PackageX, Search } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { useMainWarehouse } from '@/hooks/useLookups'
import { usePermission } from '@/hooks/usePermission'
import { useAuth } from '@/store/auth.store'
import { fmtMoney, fmtNum } from '@/lib/formatters'
import { PageHeader } from '@/components/shared/PageHeader'
import { StatCard } from '@/components/shared/StatCard'
import { BranchSelect } from '@/components/shared/BranchSelect'
import { DataTable, type Column } from '@/components/data/DataTable'
import { Badge } from '@/components/ui/Badge'
import { Input } from '@/components/ui/Field'
import { Link } from 'react-router-dom'
import { useCanViewCost } from '@/lib/costs'

/** المخزن الرئيسي (mode=main) أو مخزون الفروع (mode=branches) */
export function StockPage({ mode }: { mode: 'main' | 'branches' }) {
  const weights = useWeights()
  const { data: main } = useMainWarehouse()
  const { seesAllBranches } = usePermission()
  const canCost = useCanViewCost()
  const myBranch = useAuth((s) => s.profile?.branch_id) ?? ''
  const [branchId, setBranchId] = useState('')
  const [search, setSearch] = useState('')
  const [onlyLow, setOnlyLow] = useState(false)

  useEffect(() => {
    if (mode === 'main' && main) setBranchId(main.id)
    if (mode === 'branches' && !branchId) setBranchId(seesAllBranches ? '' : myBranch)
  }, [mode, main, seesAllBranches, myBranch]) // eslint-disable-line

  const { data, isLoading } = useQuery({
    queryKey: ['stock-status', branchId, mode],
    enabled: mode === 'main' ? !!branchId : true,
    queryFn: async () => {
      let q = supabase.from('v_stock_status').select('*').order('product_name').limit(1000)
      if (branchId) q = q.eq('branch_id', branchId)
      else if (mode === 'branches' && main) q = q.neq('branch_id', main.id)
      const { data, error } = await q
      if (error) throw error
      return data ?? []
    },
  })

  // حدود ألوان المخزون لكل فرع/بوث (قابلة للتخصيص من الإعدادات)، مع قاعدة افتراضية عامة
  const { data: colorRules } = useQuery({
    queryKey: ['inventory-color-rules'],
    queryFn: async () => {
      const { data, error } = await supabase.from('inventory_color_rules').select('branch_id, red_max, yellow_max')
      if (error) throw error
      return data ?? []
    },
    staleTime: 5 * 60_000,
  })
  const defaultRule = colorRules?.find((r) => r.branch_id === null)
  const ruleFor = (bId: string) => colorRules?.find((r) => r.branch_id === bId) ?? defaultRule ?? { red_max: 10, yellow_max: 10 }
  const stockColor = (bId: string, qty: number): 'red' | 'yellow' | 'green' => {
    const rule = ruleFor(bId)
    if (qty <= rule.red_max) return 'red'
    if (qty <= rule.yellow_max) return 'yellow'
    return 'green'
  }

  const rows = (data ?? []).filter((r) =>
    (!search || `${r.product_name} ${r.barcode ?? ''} ${r.sku}`.toLowerCase().includes(search.toLowerCase())) &&
    (!onlyLow || stockColor(r.branch_id, Number(r.qty_on_hand)) !== 'green'))

  const totalQty = qtySum(weights, rows.map((r) => ({ product_id: r.product_id, qty: r.qty_on_hand })))
  const totalVal = rows.reduce((s, r) => s + Number(r.stock_value), 0)

  const cols: Column<any>[] = [
    { key: 'product_name', header: 'المنتج', render: (r) => <Link className="font-semibold hover:text-brand-700" to={`/products/${r.product_id}/movements`}>{r.product_name}</Link> },
    ...(mode === 'branches' ? [{ key: 'branch_name', header: 'الفرع' } as Column<any>] : []),
    { key: 'barcode', header: 'الباركود', render: (r) => <span dir="ltr" className="text-xs">{r.barcode ?? '—'}</span> },
    { key: 'qty_on_hand', header: 'الكمية الحالية', render: (r) => {
      const c = stockColor(r.branch_id, Number(r.qty_on_hand))
      return <Badge tone={c === 'red' ? 'red' : c === 'yellow' ? 'amber' : 'green'}><Qty id={r.product_id} v={r.qty_on_hand} /></Badge>
    } },
    { key: 'qty_reserved', header: 'محجوزة للتحويلات', render: (r) => <Qty id={r.product_id} v={r.qty_reserved} /> },
    { key: 'qty_available', header: 'المتاحة', render: (r) => <b><Qty id={r.product_id} v={r.qty_available} /></b> },
    ...(canCost ? [
      { key: 'avg_cost', header: 'التكلفة', render: (r: any) => fmtMoney(r.avg_cost) },
      { key: 'stock_value', header: 'قيمة المخزون', render: (r: any) => fmtMoney(r.stock_value) },
    ] : []),
  ]

  return (
    <>
      <PageHeader title={mode === 'main' ? 'المخزن الرئيسي' : 'مخزون الفروع'}
        actions={mode === 'branches' && seesAllBranches && <BranchSelect includeAll onlyBranches value={branchId} onChange={setBranchId} className="w-52" />} />
      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <StatCard label="إجمالي المنتجات" value={fmtNum(rows.length)} icon={Boxes} />
        <StatCard label="إجمالي الكميات" value={totalQty} icon={Layers} tone="blue" />
        {canCost && <StatCard label="قيمة المخزون" value={fmtMoney(totalVal)} icon={Coins} tone="green" />}
        <StatCard label="أصفر / أحمر" value={`${rows.filter((r) => stockColor(r.branch_id, Number(r.qty_on_hand)) === 'yellow').length} / ${rows.filter((r) => stockColor(r.branch_id, Number(r.qty_on_hand)) === 'red').length}`} icon={AlertTriangle} tone="red" />
      </div>
      <div className="mb-4 flex flex-wrap items-center gap-3">
        <div className="relative min-w-[220px] flex-1"><Search className="pointer-events-none absolute start-3 top-2.5 h-4 w-4 text-stone-400" />
          <Input className="ps-9" placeholder="بحث..." value={search} onChange={(e) => setSearch(e.target.value)} /></div>
        <label className="flex items-center gap-2 text-sm"><input type="checkbox" className="h-4 w-4 accent-brand-700" checked={onlyLow} onChange={(e) => setOnlyLow(e.target.checked)} /><PackageX className="h-4 w-4 text-red-500" /> الأصفر والأحمر فقط</label>
      </div>
      <DataTable columns={cols} rows={rows} loading={isLoading} rowKey={(r) => `${r.branch_id}-${r.product_id}`} />
    </>
  )
}
export const MainWarehousePage = () => <StockPage mode="main" />
export const BranchStockPage = () => <StockPage mode="branches" />
