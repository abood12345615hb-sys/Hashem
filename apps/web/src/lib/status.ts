export type Tone = 'gray' | 'blue' | 'green' | 'amber' | 'red' | 'purple'

export const REQUEST_STATUS: Record<string, [string, Tone]> = {
  new: ['جديد', 'blue'], under_review: ['قيد المراجعة', 'amber'], approved: ['معتمد', 'green'],
  partially_approved: ['معتمد جزئياً', 'amber'], rejected: ['مرفوض', 'red'], issued: ['تم الصرف', 'purple'],
  in_transit: ['قيد النقل', 'purple'], received: ['تم الاستلام', 'green'],
}
export const TRANSFER_STATUS: Record<string, [string, Tone]> = {
  created: ['تم الإنشاء', 'blue'], issued: ['تم الصرف', 'purple'], in_transit: ['قيد النقل', 'amber'],
  received: ['تم الاستلام', 'green'], has_difference: ['يوجد اختلاف', 'red'], cancelled: ['ملغى', 'gray'],
}
export const SALE_STATUS: Record<string, [string, Tone]> = {
  completed: ['مكتملة', 'green'], partially_returned: ['مرتجع جزئي', 'amber'],
  returned: ['مرتجعة', 'red'], cancelled: ['ملغاة', 'gray'],
}
export const DOC_STATUS: Record<string, [string, Tone]> = {
  draft: ['مسودة', 'gray'], posted: ['مرحّلة', 'green'], cancelled: ['ملغاة', 'red'],
}
export const PAY_STATUS: Record<string, [string, Tone]> = {
  unpaid: ['غير مدفوعة', 'red'], partial: ['مدفوعة جزئياً', 'amber'], paid: ['مدفوعة', 'green'],
}
export const APPROVAL_STATUS: Record<string, [string, Tone]> = {
  pending: ['بانتظار الاعتماد', 'amber'], approved: ['معتمد', 'green'], rejected: ['مرفوض', 'red'],
}

// ── المستندات الجديدة
export const POSTED_STATUS: Record<string, [string, Tone]> = { posted: ['مرحّل', 'green'], cancelled: ['ملغى', 'red'] }
export const ORDER_STATUS: Record<string, [string, Tone]> = {
  draft: ['مسودة', 'gray'], sent: ['مُرسل للعميل', 'blue'], accepted: ['مؤكد', 'green'], rejected: ['مرفوض', 'red'],
  expired: ['منتهي', 'amber'], converted: ['مُحوَّل', 'purple'], cancelled: ['ملغى', 'red'],
}
export const PO_STATUS: Record<string, [string, Tone]> = {
  draft: ['مسودة', 'gray'], approved: ['معتمد', 'blue'], partially_received: ['مستلم جزئياً', 'amber'],
  received: ['مستلم', 'green'], cancelled: ['ملغى', 'red'],
}
export const LOAN_STATUS: Record<string, [string, Tone]> = { active: ['قائم', 'blue'], closed: ['مسدَّد', 'green'], cancelled: ['ملغى', 'red'] }
export const CUSTODY_STATUS: Record<string, [string, Tone]> = { open: ['مفتوحة', 'amber'], settled: ['مُسوّاة', 'green'], cancelled: ['ملغاة', 'red'] }
export const AMORT_STATUS: Record<string, [string, Tone]> = { active: ['جارٍ', 'blue'], completed: ['مكتمل', 'green'], cancelled: ['ملغى', 'red'] }
export const LEAVE_STATUS: Record<string, [string, Tone]> = {
  pending: ['بانتظار الاعتماد', 'amber'], approved: ['معتمدة', 'green'], rejected: ['مرفوضة', 'red'], cancelled: ['ملغاة', 'gray'],
}
export const COMPLAINT_STATUS: Record<string, [string, Tone]> = {
  pending: ['بانتظار النظر', 'amber'], reviewing: ['قيد النظر', 'blue'], resolved: ['تم الحل', 'green'], rejected: ['مرفوضة', 'red'], cancelled: ['مسحوبة', 'gray'],
}
export const ATTENDANCE_STATUS: Record<string, [string, Tone]> = {
  present: ['حاضر', 'green'], late: ['متأخر', 'amber'], absent: ['غائب', 'red'], leave: ['إجازة', 'blue'], holiday: ['عطلة', 'gray'],
}

// ── تسميات عربية لقيم الجداول في التقارير
export const COMMISSION_STATUS: Record<string, [string, Tone]> = { pending: ['قيد الانتظار', 'amber'], approved: ['معتمدة', 'blue'], paid: ['مدفوعة', 'green'] }
export const PAYROLL_STATUS: Record<string, [string, Tone]> = { draft: ['مسودة', 'gray'], approved: ['معتمد', 'blue'], paid: ['مدفوع', 'green'] }
export const DAMAGE_SOURCE: Record<string, [string, Tone]> = { manual: ['يدوي', 'gray'], sales_return: ['مرتجع مبيعات', 'amber'], count: ['جرد', 'blue'] }
export const MOVEMENT_TYPE: Record<string, string> = {
  opening: 'رصيد افتتاحي', purchase: 'شراء', purchase_return: 'مرتجع شراء', sale: 'بيع', sale_return: 'مرتجع بيع',
  transfer_out: 'تحويل صادر', transfer_in: 'تحويل وارد', count_adjustment: 'تسوية جرد', damage: 'تالف',
  exchange_in: 'استبدال (وارد)', exchange_out: 'استبدال (صادر)', adjustment: 'تعديل مخزون',
}
/** يعيد التسمية العربية لقيمة حالة، أو القيمة نفسها إن لم تُعرف */
export const statusLabel = (map: Record<string, [string, Tone]>, v: unknown) => (v == null || v === '' ? '' : map[String(v)]?.[0] ?? String(v))

/** شبكة أمان: أي قيمة إنجليزية (حالة/نوع) بصيغة snake_case تُعرض بالعربي إن كانت معروفة في أي من القوائم أعلاه */
let _enum: Record<string, string> | null = null
export function enumAr(v: unknown): string {
  const x = String(v ?? '')
  if (!/^[a-z][a-z0-9_]*$/.test(x)) return x
  if (!_enum) {
    _enum = {}
    ;[APPROVAL_STATUS, LEAVE_STATUS, COMPLAINT_STATUS, COMMISSION_STATUS, PAYROLL_STATUS, DAMAGE_SOURCE, ATTENDANCE_STATUS, CUSTODY_STATUS, LOAN_STATUS, AMORT_STATUS, PO_STATUS, ORDER_STATUS,
      POSTED_STATUS, PAY_STATUS, DOC_STATUS, SALE_STATUS, TRANSFER_STATUS, REQUEST_STATUS].forEach((m) => Object.entries(m).forEach(([k, [l]]) => { _enum![k] = l }))
    Object.entries(MOVEMENT_TYPE).forEach(([k, l]) => { _enum![k] = l })
    Object.assign(_enum, { collected: 'تم', bounced: 'مرتد', in: 'وارد', out: 'صادر', receipt: 'قبض', payment: 'صرف', active: 'نشط', inactive: 'غير نشط',
      partial: 'جزئي', partially_returned: 'مرتجع جزئي', manual: 'يدوي', received: 'تم الاستلام', completed: 'مكتمل', open: 'مفتوح', closed: 'مغلق', settled: 'مُسوّى',
      damaged: 'تالف', tester: 'تستر', stolen: 'مسروق / مفقود', other: 'أخرى', cash: 'نقدي', card: 'بطاقة', transfer: 'تحويل', approved: 'معتمد', rejected: 'مرفوض', paid: 'مدفوع', unpaid: 'غير مدفوع' })
  }
  return _enum[x] ?? x
}
