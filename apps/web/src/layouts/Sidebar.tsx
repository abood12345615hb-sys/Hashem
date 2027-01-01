import { useEffect, useMemo, useState } from 'react'
import { NavLink, useLocation } from 'react-router-dom'
import clsx from 'clsx'
import { ChevronDown, X } from 'lucide-react'
import { NAV } from './nav.config'
import { usePermission } from '@/hooks/usePermission'
import { useCompany } from '@/hooks/useLookups'
import { useAuth } from '@/store/auth.store'
import { CompanyMark } from '@/components/shared/CompanyMark'

export function Sidebar({ open, onClose }: { open: boolean; onClose: () => void }) {
  const { can, seesAllBranches } = usePermission()
  const { data: company } = useCompany()
  const profile = useAuth((s) => s.profile)
  const initial = (profile?.full_name ?? 'م').trim().charAt(0)
  const { pathname } = useLocation()
  const groups = useMemo(() => NAV.map((g) => ({ ...g, items: g.items.filter((i) =>
    (i.module === '*' || can(i.module, i.action ?? 'view') || (!!i.orModule && can(i.orModule))) && (!i.scope || seesAllBranches)) })).filter((g) => g.items.length), [can, seesAllBranches])
  // قسم الصفحة الحالية يُفتح تلقائياً (الأطول تطابقاً: /accounting/cash-flow قبل /accounting)
  const current = useMemo(() => {
    let best = '', len = -1
    for (const g of groups) for (const i of g.items) if ((i.to === '/' ? pathname === '/' : pathname === i.to || pathname.startsWith(`${i.to}/`)) && i.to.length > len) { best = g.title; len = i.to.length }
    return best
  }, [groups, pathname])
  const [open1, setOpen1] = useState(current)
  useEffect(() => { if (current) setOpen1(current) }, [current])

  return (
    <>
      {open && <div className="fixed inset-0 z-30 bg-brand-950/50 backdrop-blur-sm lg:hidden" onClick={onClose} />}
      <aside className={clsx(
        'fixed inset-y-0 start-0 z-40 flex w-[min(17rem,85vw)] flex-col lg:w-64 border-e border-gold-500/15 bg-gradient-to-b from-brand-900 via-brand-900 to-brand-950 text-cream-200 shadow-xl transition-[transform,visibility] duration-200 lg:sticky lg:top-0 lg:h-screen lg:translate-x-0',
        open ? 'visible translate-x-0' : 'invisible translate-x-full ltr:-translate-x-full lg:visible lg:!translate-x-0',
      )}>
        <div className="flex items-center justify-between px-3 pb-2 pt-4">
          {/* المستخدم الحالي: الاسم والدور والفرع */}
          <div className="flex min-w-0 flex-1 items-center gap-3 rounded-2xl border border-gold-500/20 bg-white/5 p-2.5 pe-4">
            <CompanyMark className="h-10 w-10 rounded-xl text-lg" fallback={initial} />
            <div className="min-w-0 leading-tight">
              <div className="truncate text-sm font-bold text-cream-50">{profile?.full_name ?? '—'}</div>
              <div className="truncate text-[11px] text-gold-300">{profile?.role.name}</div>
              <div className="truncate text-[10px] text-cream-400/80">{seesAllBranches ? 'كل الفروع' : profile?.branch.name}</div>
            </div>
          </div>
          <button className="ms-2 rounded-lg p-1 lg:hidden" onClick={onClose} aria-label="إغلاق"><X className="h-5 w-5" /></button>
        </div>

        {/* الأقسام: الاسم أبيض، وعند فتح القسم ذهبي وتظهر واجهاته بالأبيض. لا يظهر إلا ما يسمح به الدور والصلاحيات */}
        <nav aria-label="القائمة الرئيسية" className="flex-1 space-y-1 overflow-y-auto px-3 py-3">
          {groups.map((g) => {
            const on = open1 === g.title
            return (
              <div key={g.title}>
                <button type="button" aria-expanded={on} onClick={() => setOpen1(on ? '' : g.title)}
                  className={clsx('flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-[14.5px] font-bold transition-colors', on ? 'bg-white/5 text-gold-300' : 'text-white hover:bg-white/5')}>
                  <g.icon className={clsx('h-5 w-5 shrink-0', on ? 'text-gold-300' : 'text-white/80')} />
                  <span className="flex-1 truncate text-start">{g.title}</span>
                  <ChevronDown className={clsx('h-4 w-4 shrink-0 transition-transform duration-200', on ? 'rotate-180 text-gold-300' : 'text-white/60')} />
                </button>
                <div {...(on ? {} : { inert: '' })} className={clsx('grid transition-[grid-template-rows] duration-200 motion-reduce:transition-none', on ? 'grid-rows-[1fr]' : 'grid-rows-[0fr]')}>
                  <div className="overflow-hidden">
                    <div className="my-1 ms-5 space-y-0.5 border-s border-gold-500/25 ps-2">
                      {g.items.map((i) => (
                        <NavLink key={i.to} to={i.to} end={i.to === '/'} onClick={onClose}
                          className={({ isActive }) => clsx('group relative flex items-center gap-3 rounded-xl px-3 py-2 text-[13.5px] text-white transition-colors',
                            isActive ? 'bg-gradient-to-l from-gold-500/25 to-gold-500/10 font-bold shadow-[inset_0_0_0_1px_rgba(201,162,75,.3)]' : 'hover:bg-white/5')}>
                          {({ isActive }) => (<>
                            {isActive && <span className="absolute inset-y-1.5 end-0 w-1 rounded-full bg-gradient-to-b from-gold-300 to-gold-600" />}
                            <i.icon className={clsx('h-[18px] w-[18px] shrink-0', isActive ? 'text-gold-300' : 'text-white/70 group-hover:text-gold-300')} />
                            <span className="min-w-0">{seesAllBranches ? i.label : i.branchLabel ?? i.label}</span>
                          </>)}
                        </NavLink>
                      ))}
                    </div>
                  </div>
                </div>
              </div>
            )
          })}
        </nav>
        <div className="flex items-center justify-center gap-2 border-t border-gold-500/20 px-4 py-3 text-[10px] text-cream-400/60">
          © {company?.name ?? 'هاشم للطيب والعطور'}
        </div>
      </aside>
    </>
  )
}
