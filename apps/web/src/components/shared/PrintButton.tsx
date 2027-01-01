import type { ComponentProps, ReactNode } from 'react'
import { Printer } from 'lucide-react'
import { Button } from '@/components/ui/Button'
import { usePermission } from '@/hooks/usePermission'

/** زر طباعة يظهر فقط لمن يملك صلاحية «طباعة» لقسمه في شاشة الأدوار والصلاحيات */
export function PrintButton({ module, children, onClick, ...p }: { module: string; children?: ReactNode; onClick?: () => void } & Omit<ComponentProps<typeof Button>, 'onClick'>) {
  const { can } = usePermission()
  if (!can(module, 'print')) return null
  return <Button variant="secondary" {...p} onClick={onClick ?? (() => window.print())}><Printer className="h-4 w-4" />{children && <> {children}</>}</Button>
}
