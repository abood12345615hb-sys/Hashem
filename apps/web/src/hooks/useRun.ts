import { useCallback } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { askConfirm } from '@/store/confirm.store'

interface Opts {
  success?: string | ((data: any) => string)
  /** مفاتيح الكاش التي تُبطل بعد النجاح */
  keys?: string[]
  done?: (data: any) => void
}

/** ينفّذ طلب Supabase (rpc أو حذف...) بمعالجة خطأ ورسالة نجاح وإبطال كاش موحّدة. يعيد true عند النجاح */
export function useRun() {
  const qc = useQueryClient()
  return useCallback(async (request: PromiseLike<{ data: any; error: any }>, { success, keys, done }: Opts = {}) => {
    const { data, error } = await request
    if (error) { toast.error(errMsg(error)); return false }
    if (success) toast.success(typeof success === 'function' ? success(data) : success)
    done?.(data)
    keys?.forEach((k) => qc.invalidateQueries({ queryKey: [k] }))
    return true
  }, [qc])
}

/** تأكيد بالضغط المطوّل ثم حذف */
export function useDeleteRecord() {
  const run = useRun()
  return async (title: string, request: () => PromiseLike<{ data: any; error: any }>, opts: Opts = {}) => {
    if (!(await askConfirm({ title, tone: 'danger', hold: true, confirmLabel: 'احذف' }))) return false
    return run(request(), { success: 'تم الحذف', ...opts })
  }
}
