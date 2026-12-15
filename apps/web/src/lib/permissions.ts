/** المصدر الوحيد لقاعدة فحص الصلاحية في الواجهة (الخادم يفرضها أيضاً عبر has_permission) */
export function hasPermission(profile: { role: { code: string } } | null | undefined, permissions: Set<string>, module: string, action: string = 'view') {
  if (!profile) return false
  return profile.role.code === 'super_admin' || permissions.has(`${module}:${action}`)
}
