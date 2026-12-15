import { Suspense, useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { useQueryClient } from '@tanstack/react-query'
import { ChevronDown, ExternalLink, Maximize2, Minimize2, RefreshCw } from 'lucide-react'
import clsx from 'clsx'
import { useAuth } from '@/store/auth.store'
import { useWorkspace, type PaneCount } from '@/store/workspace.store'
import { usePermission } from '@/hooks/usePermission'
import { ErrorBoundary } from '@/app/ErrorBoundary'
import { PageHeader } from '@/components/shared/PageHeader'
import { PageSkeleton } from '@/components/ui/Skeleton'
import { WORKSPACE_VIEWS, type WorkspaceView } from '../workspaceRegistry'
import { PaneContext } from './PaneContext'

export function Workspace() {
  const uid = useAuth((s) => s.session?.user.id)
  const { can } = usePermission()
  const { prefs, maximized, load, update } = useWorkspace()
  useEffect(() => { if (uid) void load(uid) }, [uid, load])
  const allowed = WORKSPACE_VIEWS.filter((v) => can(v.module, v.action))
  return (
    <>
      <PageHeader title="مساحة العمل المتعددة" subtitle="اعرض عدة واجهات جنباً إلى جنب"
        actions={<div className="seg">
          {([2, 3, 4] as PaneCount[]).map((n) => <button key={n} className="flex-1" data-on={prefs.count === n} onClick={() => update({ count: n })}>{n === 2 ? 'واجهتان' : `${n} واجهات`}</button>)}
        </div>} />
      {!allowed.length && <p className="text-sm text-brand-400">لا توجد واجهات متاحة لصلاحياتك.</p>}
      {!!allowed.length && <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">
        {Array.from({ length: prefs.count }, (_, i) => (
          <Pane key={i} index={i} allowed={allowed} wide={prefs.count === 3 && i === 0} max={maximized === i} />
        ))}
      </div>}
    </>
  )
}

function Pane({ index, allowed, wide, max }: { index: number; allowed: WorkspaceView[]; wide: boolean; max: boolean }) {
  const qc = useQueryClient()
  const { prefs, active, ticks, update, setActive, setMaximized, refresh } = useWorkspace()
  const [q, setQ] = useState<string | null>(null)
  // الواجهة التي سُحبت صلاحيتها تظهر كخانة فارغة
  const current = allowed.find((v) => v.id === prefs.views[index])
  const choose = (id: string) => { update({ views: prefs.views.map((v, k) => (k === index ? id : v)) }); setQ(null) }
  const list = allowed.filter((v) => `${v.ar} ${v.en}`.toLowerCase().includes((q ?? '').trim().toLowerCase()))
  const icon = 'rounded-lg p-2 text-brand-500 hover:bg-cream-200'

  return (
    <div data-pane={index} data-view={current?.id} onPointerDownCapture={() => setActive(index)} onFocusCapture={() => setActive(index)} tabIndex={-1}
      className={clsx('card flex min-w-0 flex-col overflow-hidden outline-none', max ? 'fixed inset-0 z-40 !rounded-none' : 'h-[75dvh] lg:h-[max(480px,calc(100dvh-200px))]', !max && wide && 'lg:col-span-2', active === index && 'ring-2 ring-gold-400')}>
      <div className="relative flex shrink-0 items-center gap-1 border-b border-cream-300 bg-cream-50 px-2 py-1">
        <button aria-expanded={q !== null} onClick={() => setQ(q === null ? '' : null)} className="flex min-w-0 flex-1 items-center gap-2 rounded-lg p-1.5 text-sm font-bold text-brand-800">
          {current && <current.icon className="h-4 w-4 shrink-0 text-gold-600" />}
          <span className="truncate">{current?.ar ?? 'اختر واجهة'}</span><ChevronDown className="h-4 w-4 shrink-0" />
        </button>
        {current && <>
          <button aria-label="تحديث البيانات" className={icon} onClick={() => { refresh(index); void qc.invalidateQueries() }}><RefreshCw className="h-4 w-4" /></button>
          <Link aria-label="فتح في صفحة مستقلة" to={current.path} className={icon}><ExternalLink className="h-4 w-4" /></Link>
        </>}
        <button aria-label={max ? 'استعادة الحجم' : 'تكبير'} className={icon} onClick={() => setMaximized(max ? null : index)}>{max ? <Minimize2 className="h-4 w-4" /> : <Maximize2 className="h-4 w-4" />}</button>
        {q !== null && <div className="card absolute inset-x-2 top-full z-20 p-2">
          <input autoFocus className="input mb-2" placeholder="ابحث عن واجهة" value={q} onChange={(e) => setQ(e.target.value)} />
          <div className="max-h-56 overflow-y-auto">
            {list.map((v) => <button key={v.id} onClick={() => choose(v.id)} className="flex w-full items-center gap-2 rounded-lg p-2 text-start text-sm hover:bg-gold-50"><v.icon className="h-4 w-4 text-gold-600" />{v.ar}</button>)}
          </div>
        </div>}
      </div>
      <div className={clsx('min-h-0 flex-1', current?.id === 'pos' ? 'overflow-hidden' : 'overflow-auto p-3')}>
        {current ? (
          <ErrorBoundary key={`${current.id}:${ticks[index]}`}>
            <PaneContext.Provider value>
              <Suspense fallback={<PageSkeleton />}><current.component /></Suspense>
            </PaneContext.Provider>
          </ErrorBoundary>
        ) : <button onClick={() => setQ('')} className="h-full w-full text-sm text-brand-400">اختر واجهة لهذا القسم</button>}
      </div>
    </div>
  )
}
