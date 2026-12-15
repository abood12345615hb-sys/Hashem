import { useState } from 'react'
import { toISODate } from '@/lib/formatters'

/** فترة التصفية: 'month' من أول الشهر، أو عدد الأيام السابقة لليوم */
export function useDateRange(start: 'month' | number = 0) {
  const [from, setFrom] = useState(() => {
    const now = new Date()
    return toISODate(start === 'month' ? new Date(now.getFullYear(), now.getMonth(), 1) : new Date(now.getTime() - start * 86400000))
  })
  const [to, setTo] = useState(() => toISODate(new Date()))
  return { from, setFrom, to, setTo }
}

/** لأعمدة التاريخ والوقت: اليوم كاملاً بتوقيت عُمان */
export function withinDays<Q>(query: Q, column: string, from: string, to: string): Q {
  return (query as any).gte(column, `${from}T00:00:00+04:00`).lte(column, `${to}T23:59:59.999+04:00`)
}
