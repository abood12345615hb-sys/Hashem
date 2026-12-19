import { useEffect } from 'react'
import { useNavigate } from 'react-router-dom'
import { useAuth } from '@/store/auth.store'
import { onPushNavigate, syncPushAfterLogin } from '@/lib/push'

/** بعد الدخول: يسجّل هذا الجهاز لاستقبال الإشعارات والتطبيق مغلق، ويفتح الصفحة المناسبة عند الضغط على إشعار */
export function PushSync() {
  const navigate = useNavigate()
  const userId = useAuth((s) => s.profile?.id)
  useEffect(() => onPushNavigate((p) => navigate(p)), [navigate])
  useEffect(() => { if (userId) void syncPushAfterLogin() }, [userId])
  return null
}
