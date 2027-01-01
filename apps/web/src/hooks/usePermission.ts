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
    /** الأرباح والخسائر: من يملك صلاحية عرضها (افتراضياً مدير النظام والمحاسب) */
    canSeeProfit: can('profit_loss'),
    /** ضبط إعدادات الخصم: مدير النظام والإدارة الرئيسية */
    isTopManager: role === 'super_admin' || role === 'head_office',
    /** اعتماد طلبات البضاعة وتحديد كمياتها وإنشاء تحويلها: مدير المخزن والإدارة (نفس قاعدة الخادم) */
    canDecideRequests: can('requests', 'approve'),
    /** المبالغ الكبيرة: مدير النظام والإدارة الرئيسية والمحاسب */
    canLargeAmount: role === 'super_admin' || role === 'head_office' || role === 'accountant',
    /** استلام التحويلات: من الفرع المستلم نفسه أو مدير المخزن — لا من الإدارة والمحاسب (فصل المهام) */
    canReceiveTransfers: can('transfers', 'update') && !['super_admin', 'head_office', 'accountant'].includes(role),
  }
}
