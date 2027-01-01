/**
 * مصفوفة الصلاحيات: كل خانة معروضة لها أثر فعلي في الخادم أو الواجهة (جدول permissions لا يحوي غيرها).
 * الحذف النهائي لمدير النظام فقط، فلا يظهر له عمود.
 */
export const ACTIONS: [string, string][] = [['view', 'عرض'], ['create', 'إضافة'], ['update', 'تعديل'], ['print', 'طباعة'], ['export', 'تصدير'], ['approve', 'اعتماد'], ['cancel', 'إلغاء']]
export const MODULES: Record<string, string> = {
  dashboard: 'لوحة التحكم', sales_chart: 'حركة المبيعات (لوحة التحكم)', products: 'المنتجات', categories: 'التصنيفات', inventory: 'المخزون', costs: 'تكلفة الشراء (عرض)', wholesale: 'سعر الجملة (عرض)', gifts: 'الهدايا', kiosk_permits: 'أذونات البوثات', online_stock: 'مخزون الأونلاين', analytics: 'تحليل الإدارة', sod: 'فصل المهام', discounts: 'تجاوز حد الخصم (اعتماد)', pricing: 'التسعيرة', requests: 'طلبات البضاعة', transfers: 'التحويلات', stock_counts: 'الجرد', damaged: 'التالف',
  suppliers: 'الموردون', purchases: 'المشتريات', pos: 'نقطة البيع', sales: 'الفواتير', customers: 'العملاء', returns: 'المرتجعات', exchanges: 'الاستبدال', shifts: 'الورديات',
  expenses: 'المصروفات', income: 'الإيرادات الأخرى', cashbox: 'الصندوق', branch_accounts: 'حسابات الفروع', taxes: 'الضرائب', profit_loss: 'الأرباح والخسائر', accounting: 'المحاسبة',
  vouchers: 'سندات القبض والصرف', cheques: 'الشيكات', fixed_assets: 'الأصول الثابتة', budgets: 'الموازنات', stock_adjustments: 'تسويات المخزون',
  employees: 'الموظفون', payroll: 'الرواتب', commissions: 'العمولات', reports: 'التقارير', branches: 'الفروع', users: 'المستخدمون', roles: 'الأدوار', audit: 'سجل العمليات', settings: 'الإعدادات',
  currencies: 'العملات', sales_orders: 'عروض وأوامر البيع', purchase_orders: 'أوامر الشراء', supplier_bills: 'فواتير الموردين', party_notes: 'الإشعارات المدينة والدائنة',
  fund_transfers: 'التحويل بين الصناديق', custody: 'العُهد', loans: 'القروض', bad_debts: 'الديون المعدومة', vat_returns: 'الإقرار الضريبي', zakat: 'الزكاة',
  amortization: 'المقدم والمؤجل', attendance: 'الحضور', leaves: 'الإجازات',
  complaints: 'الشكاوى', notes: 'ملاحظات الإدارة',
}

/** ماذا تفتح الخانة بالضبط، حين لا يكفي اسم العمود */
export const HINTS: Record<string, string> = {
  'dashboard:view': 'فتح لوحة التحكم ومساحة العمل', 'sales_chart:view': 'رسم حركة المبيعات في لوحة التحكم',
  'discounts:approve': 'البيع بخصم أعلى من السقف المحدد في الإعدادات', 'sales:approve': 'البيع الآجل فوق حد ائتمان العميل', 'sales:print': 'إعادة طباعة الفاتورة من صفحة الفواتير',
  'products:print': 'طباعة الباركود', 'audit:export': 'تصدير سجل العمليات إلى Excel',
  'requests:create': 'طلب بضاعة بالاسم', 'requests:approve': 'اعتماد طلبات البضاعة وتحديد كمياتها',
  'transfers:create': 'إنشاء تحويل بضاعة', 'transfers:approve': 'صرف التحويل من المخزن', 'transfers:update': 'تأكيد الاستلام، أو وضع التحويل في الطريق', 'transfers:cancel': 'إلغاء تحويل لم يُصرف',
  'shifts:view': 'ورديات موقعه وبوثاته (ورديات كل الفروع لمدير النظام فقط)', 'shifts:create': 'فتح وردية', 'shifts:approve': 'إغلاق وردية موظف آخر في موقعه', 'pos:create': 'البيع من نقطة البيع',
  'customers:update': 'تعديل العميل وتسجيل تحصيل منه', 'purchases:update': 'مرتجع الشراء وتسجيل دفعة للمورد', 'returns:create': 'تنفيذ مرتجع بيع',
  'expenses:update': 'تعديل خيار «خصم من مبيعات اليوم»', 'expenses:cancel': 'إلغاء مصروف مسجل',
  'attendance:view': 'كشف حضور موظفي الفرع (كل موظف يسجل حضوره هو دون صلاحية)', 'attendance:update': 'تعديل حضور الموظفين يدوياً',
  'leaves:view': 'إجازات موظفي الفرع (كل موظف يرى إجازاته دون صلاحية)', 'leaves:create': 'طلب إجازة نيابة عن موظف آخر', 'leaves:update': 'تعديل أنواع الإجازات', 'leaves:approve': 'اعتماد الإجازات ورفضها',
  'complaints:view': 'الاطلاع على شكاوى الموظفين', 'complaints:approve': 'البتّ في الشكاوى',
  'gifts:create': 'صرف هدية', 'gifts:update': 'تحديد حصص الهدايا للفروع', 'kiosk_permits:create': 'فتح إذن تشغيل لبوث', 'kiosk_permits:update': 'تمديد الإذن أو إقفاله',
  'costs:view': 'ظهور سعر الشراء والتكلفة في كل الشاشات', 'wholesale:view': 'ظهور سعر الجملة', 'profit_loss:view': 'الأرباح والخسائر وهوامش الربح في كل الشاشات',
  'cheques:approve': 'تحصيل الشيك أو ارتداده', 'custody:approve': 'تسوية العهدة', 'loans:update': 'سداد أقساط القرض', 'branch_accounts:approve': 'اعتماد توريدات الفروع',
  'fixed_assets:approve': 'الإهلاك والاستبعاد', 'budgets:approve': 'اعتماد الموازنة', 'payroll:approve': 'اعتماد الرواتب وصرفها', 'settings:create': 'إضافة وحدة منتجات جديدة', 'settings:update': 'تعديل الإعدادات والوحدات (ضريبة نقطة البيع والخمول وألوان المخزون لمدير النظام فقط)',
  'accounting:approve': 'الترحيل والإقفال وإعدادات الدليل المحاسبي', 'accounting:cancel': 'عكس قيد يدوي', 'stock_counts:approve': 'اعتماد الجرد وترحيل فروقاته', 'stock_counts:update': 'إدخال الكميات الفعلية',
}

/** أعمال على مستوى الشركة كلها: لا معنى لها لدور محصور في فرع واحد (الخادم يرفضها) */
const ALL_BRANCHES_ONLY = new Set(['branches:view', 'branches:create', 'branches:update', 'online_stock:view', 'online_stock:create', 'sod:view',
  'kiosk_permits:create', 'kiosk_permits:update', 'gifts:update', 'transfers:create', 'requests:approve'])
/** اعتماد العمليات الموقوفة في «فصل المهام»: مدير النظام والإدارة الرئيسية والمحاسب فقط */
const LARGE_AMOUNT_ONLY = new Set(['stock_adjustments', 'purchases', 'damaged', 'expenses', 'vouchers', 'supplier_bills', 'fund_transfers'].map((m) => `${m}:approve`))

/** سبب إغلاق الخانة لهذا الدور، أو null إن كانت متاحة */
export function lockedFor(role: { code: string; all_branches?: boolean } | null | undefined, module: string, action: string): string | null {
  if (!role || role.code === 'super_admin') return null
  const k = `${module}:${action}`
  if (ALL_BRANCHES_ONLY.has(k) && !role.all_branches) return 'للأدوار التي ترى كل الفروع فقط'
  if (LARGE_AMOUNT_ONLY.has(k) && !['head_office', 'accountant'].includes(role.code)) return 'اعتماد المبالغ الكبيرة: مدير النظام والإدارة الرئيسية والمحاسب فقط'
  return null
}
export const hintFor = (module: string, action: string) => HINTS[`${module}:${action}`] ?? (LARGE_AMOUNT_ONLY.has(`${module}:${action}`) ? 'اعتماد العمليات الموقوفة في «فصل المهام»' : undefined)
