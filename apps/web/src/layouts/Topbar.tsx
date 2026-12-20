import { Menu, LogOut, MapPin } from 'lucide-react'
import { useNavigate } from 'react-router-dom'
import { useAuth } from '@/store/auth.store'
import { NotificationBell } from './NotificationBell'
import { LangToggle } from '@/components/shared/LangToggle'
import { InstallButton } from '@/components/shared/InstallApp'
import { ThemeToggle } from '@/components/shared/ThemeToggle'
import { AccountMenu } from '@/components/shared/AccountMenu'
import { isNative } from '@/lib/platform'

// داخل تطبيقات الجوال وويندوز المثبّتة لا تظهر روابط تنزيل النسخ الأخرى (متطلب App Store 2.3.10)
const inAppShell = isNative() || (typeof window !== 'undefined' && !!(window as any).hashimDesktop)

export function Topbar({ onMenu }: { onMenu: () => void }) {
  const profile = useAuth((s) => s.profile)
  const signOut = useAuth((s) => s.signOut)
  const nav = useNavigate()
  const initial = profile?.full_name?.trim()?.[0] ?? 'م'

  return (
    <header className="sticky top-0 z-20 flex items-center justify-between border-b border-gold-500/15 bg-cream-50/80 px-3 py-2.5 backdrop-blur-md sm:px-4 sm:py-3 lg:px-6">
      <button className="rounded-xl p-2 text-brand-600 hover:bg-cream-200 lg:hidden" onClick={onMenu}><Menu className="h-5 w-5" /></button>
      <div className="hidden items-center gap-1.5 rounded-full border border-gold-300/60 bg-gold-50 px-3 py-1 text-sm text-gold-800 lg:flex">
        <MapPin className="h-4 w-4" /> <b>{profile?.branch.name}</b>
      </div>
      <div className="flex items-center gap-1.5 sm:gap-3">
        <ThemeToggle />
        <LangToggle />
        {!inAppShell && <InstallButton />}
        <NotificationBell />
        <AccountMenu name={profile?.full_name} role={profile?.role.name} initial={initial} />
        <button title="تسجيل الخروج" className="rounded-xl p-2 text-brand-500 hover:bg-red-50 hover:text-red-700"
          onClick={async () => { await signOut(); nav('/login') }}>
          <LogOut className="h-5 w-5" />
        </button>
      </div>
    </header>
  )
}
