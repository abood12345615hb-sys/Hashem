import { hasPermission } from '@/lib/permissions'
import { useCallback } from 'react'
import { useAuth } from '@/store/auth.store'

export function usePermission() {
  const profile = useAuth((s) => s.profile)
  const permissions = useAuth((s) => s.permissions)
  const can = useCallback(
    (module: string, action: string = 'view') => hasPermission(profile, permissions, module, action),
    [profile, permissions],
  )
  const role = profile?.role.code ?? ''
  return {
    can, profile, role,
    seesAllBranches: !!profile?.role.all_branches || role === 'super_admin',
    /** الأرباح والخسائر: مدير النظام والمحاسب فقط */
    canSeeProfit: role === 'super_admin' || role === 'accountant',
    /** تحديد سقف الخصم وقبول الطلبات وإنشاء تحويلها: مدير النظام والإدارة الرئيسية */
    isTopManager: role === 'super_admin' || role === 'head_office',
    /** المبالغ الكبيرة: مدير النظام والإدارة الرئيسية والمحاسب */
    canLargeAmount: role === 'super_admin' || role === 'head_office' || role === 'accountant',
    /** استلام التحويلات: مدير الفرع ومدير المخزن */
    canReceiveTransfers: role === 'branch_manager' || role === 'warehouse_manager',
  }
}
