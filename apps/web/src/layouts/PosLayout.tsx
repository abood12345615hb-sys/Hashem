import { Outlet, Link } from 'react-router-dom'
import { ArrowRight, Gift } from 'lucide-react'
import { usePermission } from '@/hooks/usePermission'
import { useAuth } from '@/store/auth.store'
import { RealtimeSync } from './RealtimeSync'
import { PushSync } from './PushSync'
import { UpdateBar } from '@/components/shared/UpdateBar'
import { GlobalShortcuts } from '@/components/shared/ShortcutHelpModal'
import { ThemeToggle } from '@/components/shared/ThemeToggle'
import { CompanyMark } from '@/components/shared/CompanyMark'

// واجهة البيع: بدون سايدبار، بأزرار كبيرة وشاشة كاملة
export function PosLayout() {
  const profile = useAuth((s) => s.profile)
  const { can } = usePermission()
  return (
    <div className="flex h-[100dvh] flex-col bg-cream-100">
      <RealtimeSync />
      <PushSync />
      <GlobalShortcuts />
      <header className="flex shrink-0 items-center gap-3 border-b-2 border-gold-500 bg-gradient-to-l from-brand-900 to-brand-800 px-3 py-2 text-cream-100">
        <Link to="/" aria-label="الرئيسية" className="flex items-center gap-1 rounded-lg p-2 text-sm text-gold-300 hover:text-gold-100"><ArrowRight className="h-5 w-5" /><span className="hidden sm:inline">الرئيسية</span></Link>
        <CompanyMark className="h-9 w-9 rounded-lg text-base" fallback={(profile?.branch.name ?? 'هـ').trim().charAt(0)} />
        <div className="min-w-0 flex-1 leading-tight">
          <b className="block truncate text-sm text-gold-300">{profile?.branch.name}</b>
          <span className="block truncate text-xs">البائع: {profile?.full_name}</span>
        </div>
        <ThemeToggle className="!text-gold-300 hover:!bg-white/10" />
        {can('gifts', 'create') && <Link to="/gifts" className="flex shrink-0 items-center gap-1 whitespace-nowrap rounded-lg border border-gold-500/60 px-3 py-2 text-sm text-gold-300 hover:text-gold-100"><Gift className="h-4 w-4" /> صرف هدية</Link>}
      </header>
      <UpdateBar />
      <main className="min-h-0 flex-1"><Outlet /></main>
    </div>
  )
}
