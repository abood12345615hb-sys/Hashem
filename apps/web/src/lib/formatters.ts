import { LOCALE, currencyLabel } from './i18n'
// العملة الأساسية: الريال العماني (3 خانات عشرية = بيسة). الرمز يُحدَّث من جدول العملات عند تشغيل التطبيق.
let currency = import.meta.env.VITE_CURRENCY_LABEL ?? 'ر.ع.'
let decimals = 3
let nf = new Intl.NumberFormat(LOCALE, { minimumFractionDigits: decimals, maximumFractionDigits: decimals })
const nInt = new Intl.NumberFormat(LOCALE, { maximumFractionDigits: 3 })
const fcFormatters = new Map<number, Intl.NumberFormat>()

/** يضبط رمز العملة الأساسية وعدد خاناتها (يُستدعى بعد قراءة جدول العملات) */
export function setBaseCurrency(symbol: string, places = 3) {
  currency = symbol || currency
  if (places !== decimals) {
    decimals = places
    nf = new Intl.NumberFormat(LOCALE, { minimumFractionDigits: decimals, maximumFractionDigits: decimals })
  }
}
export const baseCurrencySymbol = () => currencyLabel(currency)
export const moneyDecimals = () => decimals

export const fmtMoney = (n: number | string | null | undefined, withCurrency = true) => {
  const v = Number(n ?? 0)
  return withCurrency ? `${nf.format(v)} ${currencyLabel(currency)}` : nf.format(v)
}

/** مبلغ بعملة أجنبية: fmtFc(150, '$', 2) ← «150.00 $» */
export const fmtFc = (n: number | string | null | undefined, symbol: string, places = 2) => {
  let f = fcFormatters.get(places)
  if (!f) { f = new Intl.NumberFormat(LOCALE, { minimumFractionDigits: places, maximumFractionDigits: places }); fcFormatters.set(places, f) }
  return `${f.format(Number(n ?? 0))} ${symbol}`
}

export const fmtNum = (n: number | string | null | undefined) => nInt.format(Number(n ?? 0))

/** التواريخ والأوقات: أرقام إنجليزية بترتيب يسار←يمين دائماً (معزولة عن اتجاه الصفحة RTL) */
const LRI = '\u2066', PDI = '\u2069'
const tOnly = new Intl.DateTimeFormat('en-GB', { hour: '2-digit', minute: '2-digit', hour12: false })
const ltr = (x: string) => LRI + x + PDI
const parseD = (d: string | Date) => (typeof d === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(d) ? new Date(`${d}T00:00:00`) : new Date(d))

/** الصيغة الموحدة في كل الواجهات: 2026/12/13 */
const ymd = (d: Date) => `${d.getFullYear()}/${String(d.getMonth() + 1).padStart(2, '0')}/${String(d.getDate()).padStart(2, '0')}`
export const fmtDate = (d: string | Date | null | undefined) => (d ? ltr(ymd(parseD(d))) : '—')
export const fmtDateTime = (d: string | Date | null | undefined) => (d ? ltr(`${ymd(parseD(d))} ${tOnly.format(parseD(d))}`) : '—')
export const fmtTime = (d: string | Date | null | undefined) => (d ? ltr(tOnly.format(new Date(d))) : '—')

/** تقريب المبالغ بدقة العملة الأساسية (3 خانات للريال العماني). الاسم محفوظ للتوافق مع الشاشات القائمة. */
export const round2 = (n: number) => Math.round((n + Number.EPSILON) * 1000) / 1000
export const roundMoney = round2

export const toISODate = (d: Date) => {
  const z = new Date(d.getTime() - d.getTimezoneOffset() * 60000)
  return z.toISOString().slice(0, 10)
}

/** مجموع حقل رقمي عبر صفوف */
export const sumBy = (rows: any[] | undefined, k: string) => (rows ?? []).reduce((s, r) => s + Number(r[k] ?? 0), 0)
