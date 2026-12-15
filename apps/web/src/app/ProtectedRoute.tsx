import { Navigate, Outlet, useLocation } from 'react-router-dom'
import { useAuth } from '@/store/auth.store'
import { usePermission } from '@/hooks/usePermission'
import { ShieldAlert } from 'lucide-react'
import { AppShellSkeleton } from '@/components/ui/Skeleton'
import { DeviceGate } from './DeviceGate'
import { IdleLogout } from '@/components/shared/IdleLogout'

/** حماية المسارات: تسجيل الدخول أولاً، ثم صلاحية القسم (module/action) */
export function ProtectedRoute({ module, action = 'view', allBranches, roles }: { module?: string; action?: string; allBranches?: boolean; roles?: string[] }) {
  const { session, loading, profile, deviceStatus } = useAuth()
  const { can, seesAllBranches, role } = usePermission()
  const loc = useLocation()

  if (loading) return <AppShellSkeleton />
  if (!session || !profile) return <Navigate to="/login" replace state={{ from: loc.pathname }} />
  if (deviceStatus === 'pending' || deviceStatus === 'blocked') return <DeviceGate status={deviceStatus} />
  if ((module && !can(module, action)) || (allBranches && !seesAllBranches) || (roles && !roles.includes(role))) {
    return (
      <div className="card mx-auto mt-16 max-w-md p-10 text-center">
        <ShieldAlert className="mx-auto mb-3 h-12 w-12 text-red-400" />
        <div className="font-bold">ليست لديك صلاحية للوصول إلى هذه الصفحة</div>
      </div>
    )
  }
  return <><IdleLogout /><Outlet /></>
}
