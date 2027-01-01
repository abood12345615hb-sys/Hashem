import { create } from 'zustand'
import { round2 } from '@/lib/formatters'

export interface CartItem {
  product_id: string
  name: string
  barcode: string | null
  unit_price: number
  qty: number
  discount: number // خصم السطر (قيمة)
  tax_rate: number
  max_qty: number // المتاح في الفرع
}

export interface CartCustomer { id: string | null; name: string; phone: string | null }

interface CartState {
  items: CartItem[]
  headerDiscount: number
  /** العميل إلزامي في كل بيع: مسجّل (id) أو جديد بالاسم والرقم (يُنشئه الخادم برقمه) */
  customer: CartCustomer | null
  /** أمر بيع/عرض سعر محمَّل في السلة: يُغلق تلقائياً عند إتمام البيع */
  salesOrder: { id: string; no: string } | null
  loadOrder: (o: { id: string; no: string; customer: CartCustomer | null; headerDiscount: number; items: Omit<CartItem, 'max_qty'>[] }) => void
  /** step: الكمية المضافة في كل ضغطة (1، أو أقل لمنتج وزن تبقى منه أقل من كيلو) */
  add: (item: Omit<CartItem, 'qty' | 'discount'>, step?: number) => string | null
  setQty: (id: string, qty: number) => void
  setDiscount: (id: string, d: number) => void
  setPrice: (id: string, p: number) => void
  remove: (id: string) => void
  setHeaderDiscount: (d: number) => void
  setCustomer: (c: CartState['customer']) => void
  clear: () => void
}

export const useCart = create<CartState>((set, get) => ({
  items: [],
  headerDiscount: 0,
  customer: null,
  salesOrder: null,
  loadOrder: (o) => set({
    salesOrder: { id: o.id, no: o.no }, customer: o.customer, headerDiscount: o.headerDiscount,
    items: o.items.map((i) => ({ ...i, max_qty: Number.MAX_SAFE_INTEGER })),
  }),
  add: (item, step = 1) => {
    const ex = get().items.find((i) => i.product_id === item.product_id)
    const nextQty = round2((ex?.qty ?? 0) + step)
    if (nextQty > item.max_qty) return 'الكمية المتاحة غير كافية'
    set({
      items: ex
        ? get().items.map((i) => (i.product_id === item.product_id ? { ...i, qty: nextQty } : i))
        : [...get().items, { ...item, qty: step, discount: 0 }],
    })
    return null
  },
  setQty: (id, qty) =>
    set({ items: get().items.map((i) => (i.product_id === id ? { ...i, qty: Math.max(0, Math.min(qty, i.max_qty)) } : i)) }),
  setDiscount: (id, d) =>
    set({ items: get().items.map((i) => (i.product_id === id ? { ...i, discount: Math.max(0, d) } : i)) }),
  setPrice: (id, p) =>
    set({ items: get().items.map((i) => (i.product_id === id ? { ...i, unit_price: Math.max(0, p) } : i)) }),
  remove: (id) => set({ items: get().items.filter((i) => i.product_id !== id) }),
  setHeaderDiscount: (d) => set({ headerDiscount: Math.max(0, d) }),
  setCustomer: (customer) => set({ customer }),
  clear: () => set({ items: [], headerDiscount: 0, customer: null, salesOrder: null }),
}))

/** إجمالي السلة قبل الضريبة (نفس معادلات fn_create_sale — patch_49).
 *  net = المجموع − الخصم، وهو ما يدفعه العميل نقداً أو تحويلاً. rate = نسبة الضريبة التي تُضاف عليه عند الدفع بالشبكة. */
export function computeSale(items: CartItem[], headerDiscount: number) {
  let gross = 0, lineDiscount = 0, rated = 0
  for (const i of items) {
    const net = i.qty * i.unit_price - i.discount
    gross += i.qty * i.unit_price
    lineDiscount += i.discount
    rated += net * i.tax_rate
  }
  const discount = lineDiscount + headerDiscount
  const linesNet = gross - lineDiscount
  return { gross: round2(gross), discount: round2(discount), net: round2(gross - discount), rate: linesNet > 0 ? rated / linesNet : 0 }
}

/** مبلغ الشبكة شامل ضريبته: الضريبة المستخرجة منه = النسبة على ما يقابله من صافي الفاتورة بالضبط */
export const cardTax = (cardAmount: number, rate: number) => round2((cardAmount * rate) / (100 + rate))
export const withCardTax = (net: number, rate: number) => round2(net + round2((net * rate) / 100))
export const withoutCardTax = (amount: number, rate: number) => round2(amount - cardTax(amount, rate))
