import { NavLink } from 'react-router-dom'
import clsx from 'clsx'
import { X } from 'lucide-react'
import { NAV } from './nav.config'
import { usePermission } from '@/hooks/usePermission'
import { useCompany } from '@/hooks/useLookups'
import { useAuth } from '@/store/auth.store'

export function Sidebar({ open, onClose }: { open: boolean; onClose: () => void }) {
  const { can, seesAllBranches, role } = usePermission()
  const { data: company } = useCompany()
  const profile = useAuth((s) => s.profile)
  const initial = (profile?.full_name ?? 'م').trim().charAt(0)

  return (
    <>
      {open && <div className="fixed inset-0 z-30 bg-brand-950/50 backdrop-blur-sm lg:hidden" onClick={onClose} />}
      <aside className={clsx(
        'fixed inset-y-0 start-0 z-40 flex w-[min(17rem,85vw)] flex-col lg:w-64 border-e border-gold-500/15 bg-gradient-to-b from-brand-900 via-brand-900 to-brand-950 text-cream-200 shadow-xl transition-[transform,visibility] duration-200 lg:sticky lg:top-0 lg:h-screen lg:translate-x-0',
        open ? 'visible translate-x-0' : 'invisible translate-x-full ltr:-translate-x-full lg:visible lg:!translate-x-0',
      )}>
        {/* هوية الشركة */}
        <div className="relative flex items-center gap-3 px-4 pb-3 pt-5">
          <div className="pointer-events-none absolute inset-x-0 top-0 h-24 bg-[radial-gradient(220px_90px_at_50%_0%,rgba(201,162,75,.18),transparent)]" />
          {company?.logo_url
            ? <img src={company.logo_url} className="relative h-9 w-9 rounded-lg bg-white object-contain p-0.5" alt="" />
            : <span className="relative flex h-9 w-9 items-center justify-center rounded-lg border border-gold-500/40 text-lg font-bold text-gold-300">{(company?.name ?? 'هـ').trim().charAt(0)}</span>}
          <span className="relative min-w-0 flex-1 truncate text-[17px] font-bold text-gold-300">{company?.name ?? 'هاشم للطيب'}</span>
          <button className="relative lg:hidden" onClick={onClose} aria-label="إغلاق"><X className="h-5 w-5" /></button>
        </div>
        <div className="mx-4 h-px bg-gradient-to-l from-transparent via-gold-500/40 to-transparent" />
        <div className="flex items-center justify-between px-4 py-4">
          {/* المستخدم الحالي: الاسم والدور والفرع */}
          <div className="flex min-w-0 items-center gap-3 rounded-2xl border border-gold-500/15 bg-white/5 p-2.5 pe-4">
            <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-gold-300 to-gold-600 text-lg font-bold text-brand-950 shadow-gold">{initial}</div>
            <div className="min-w-0 leading-tight">
              <div className="truncate text-sm font-bold text-cream-50">{profile?.full_name ?? '—'}</div>
              <div className="truncate text-[11px] text-gold-300">{profile?.role.name}</div>
              <div className="truncate text-[10px] text-cream-400/80">{seesAllBranches ? 'كل الفروع' : profile?.branch.name}</div>
            </div>
          </div>
        </div>

        <nav className="flex-1 space-y-5 overflow-y-auto px-3 py-4">
          {NAV.map((g) => {
            const items = g.items.filter((i) => (i.module === '*' || can(i.module, 'view')) && (!i.scope || seesAllBranches) && (!i.roles || i.roles.includes(role)))
            if (!items.length) return null
            return (
              <div key={g.title}>
                <div className="mb-1.5 flex items-center gap-2 px-3 text-[11px] font-semibold text-gold-500/90"><span className="h-1 w-1 rotate-45 bg-gold-500/80" />{g.title}</div>
                {items.map((i) => (
                  <NavLink key={i.to} to={i.to} end={i.to === '/'} onClick={onClose}
                    className={({ isActive }) => clsx('group relative flex items-center gap-3 rounded-xl px-3 py-2 text-[13.5px] transition',
                      isActive ? 'bg-gradient-to-l from-gold-500/20 to-gold-500/5 font-semibold text-gold-200 shadow-[inset_0_0_0_1px_rgba(201,162,75,.22)]' : 'text-cream-300/90 hover:bg-white/5 hover:text-cream-50')}>
                    {({ isActive }) => (<>
                      {isActive && <span className="absolute inset-y-1.5 end-0 w-1 rounded-full bg-gradient-to-b from-gold-300 to-gold-600" />}
                      <i.icon className={clsx('h-[18px] w-[18px] shrink-0', isActive ? 'text-gold-300' : 'text-cream-400/70 group-hover:text-gold-300')} /> {seesAllBranches ? i.label : i.branchLabel ?? i.label}
                    </>)}
                  </NavLink>
                ))}
              </div>
            )
          })}
        </nav>
        <div className="flex items-center justify-center gap-2 border-t border-gold-500/20 px-4 py-3 text-[10px] text-cream-400/60">
          {company?.logo_url && <img src={company.logo_url} className="h-5 w-5 rounded bg-surface object-contain" alt="" />}
          © {company?.name ?? 'هاشم للطيب والعطور'}
        </div>
      </aside>
    </>
  )
}
