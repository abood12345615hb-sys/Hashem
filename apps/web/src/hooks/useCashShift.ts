import { useAuth } from '@/store/auth.store'
import { useOpenShift, usePaymentMethods } from '@/hooks/useLookups'

/** طرق الدفع + ربط الحركة النقدية بوردية المستخدم المفتوحة في نفس الفرع */
export function useCashShift() {
  const userId = useAuth((s) => s.session?.user.id)
  const { data: shift } = useOpenShift(userId)
  const { data: methods } = usePaymentMethods()
  const shiftIdFor = (methodId: string, branchId: string) =>
    methods?.find((m) => m.id === methodId)?.is_cash && shift && shift.branch_id === branchId ? shift.id : null
  return { shift, methods, shiftIdFor }
}
