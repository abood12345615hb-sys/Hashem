import { Moon, Sun } from 'lucide-react'
import clsx from 'clsx'
import { useTheme } from '@/store/theme.store'

/** زر الوضع الداكن/الفاتح */
export function ThemeToggle({ className = '' }: { className?: string }) {
  const dark = useTheme((s) => s.dark)
  const toggle = useTheme((s) => s.toggle)
  return (
    <button type="button" onClick={toggle} aria-pressed={dark} aria-label={dark ? 'التبديل إلى الوضع الفاتح' : 'التبديل إلى الوضع الداكن'}
      title={dark ? 'الوضع الفاتح' : 'الوضع الداكن'}
      className={clsx('group relative flex h-9 w-9 items-center justify-center overflow-hidden rounded-xl text-brand-600 transition hover:bg-cream-200 hover:text-gold-600', className)}>
      <Sun className={clsx('absolute h-[18px] w-[18px] transition duration-300', dark ? 'rotate-0 scale-100 opacity-100' : '-rotate-90 scale-50 opacity-0')} />
      <Moon className={clsx('absolute h-[18px] w-[18px] transition duration-300', dark ? 'rotate-90 scale-50 opacity-0' : 'rotate-0 scale-100 opacity-100')} />
    </button>
  )
}
