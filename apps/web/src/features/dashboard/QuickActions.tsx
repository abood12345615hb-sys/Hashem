import { useState } from 'react'
import { Link } from 'react-router-dom'
import { Settings2 } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { useAuth } from '@/store/auth.store'
import { usePermission } from '@/hooks/usePermission'
import { ACTION_GROUPS } from '@/features/actions/catalog'
import { CustomizeScreen } from './CustomizeScreen'

const DEFAULTS = ['بيع جديد', 'إضافة منتج', 'طلب بضاعة', 'ورقة الملاحظات']
const tile = 'flex min-w-0 items-center justify-center gap-2 rounded-2xl border border-gold-400/30 bg-white/5 font-semibold text-cream-100 hover:bg-gold-400/15'
const SIZES = {
  s: { name: 'صغير', box: 'px-3 py-1.5 text-xs', icon: 'h-4 w-4' },
  m: { name: 'متوسط', box: 'px-4 py-2.5 text-sm', icon: 'h-[18px] w-[18px]' },
  l: { name: 'كبير', box: 'col-span-2 flex-col px-7 py-5 text-base', icon: 'h-8 w-8' },
}
type Size = keyof typeof SIZES

export function QuickActions() {
  const { can } = usePermission()
  const profile = useAuth((s) => s.profile) as any
  const all = ACTION_GROUPS.flatMap((g) => g.items).filter((i) => can(i.module, i.action))
  const stored: (string | { l: string; s: Size })[] = Array.isArray(profile?.dashboard_actions) ? profile.dashboard_actions : []
  const [saved, setSaved] = useState<string[]>(() => stored.length ? stored.map((x) => typeof x === 'string' ? x : x.l) : DEFAULTS)
  const [sizes, setSizes] = useState<Record<string, Size>>(() => Object.fromEntries(stored.flatMap((x) => typeof x === 'string' ? [] : [[x.l, x.s]])))
  const [draftSizes, setDraftSizes] = useState<Record<string, Size>>({})
  const sizeOf = (m: Record<string, Size>, l: string): Size => SIZES[m[l]] ? m[l] : 'm'
  const [draft, setDraft] = useState<string[] | null>(null)
  const find = (l: string) => all.find((i) => i.label === l)

  async function save() {
    const names = draft!.filter(find)
    const next = names.map((l) => sizeOf(draftSizes, l) === 'm' ? l : { l, s: draftSizes[l] })
    const { error } = await supabase.rpc('fn_set_my_dashboard_actions', { p_actions: next })
    if (error) return toast.error(errMsg(error))
    useAuth.setState({ profile: { ...profile, dashboard_actions: next } })
    setSaved(names.length ? names : DEFAULTS); setSizes(draftSizes); setDraft(null)
  }

  return (
    <div className="grid w-full grid-cols-2 gap-2 sm:flex sm:w-auto sm:flex-wrap sm:items-stretch">
      {saved.map((l) => { const a = find(l); const z = SIZES[sizeOf(sizes, l)]; return a && <Link key={l} to={a.to} className={`${tile} ${z.box}`}><a.icon className={`${z.icon} text-gold-300`} /> {l}{a.shortcut && <kbd dir="ltr" className="hidden rounded bg-white/10 px-1.5 text-[10px] text-gold-200 lg:inline">{a.shortcut}</kbd>}</Link> })}
      <button className={`${tile} ${SIZES.m.box}`} onClick={() => { setDraftSizes(sizes); setDraft(saved.filter(find)) }}><Settings2 className="h-4 w-4" /> تخصيص</button>
      {draft && <CustomizeScreen all={all} draft={draft} setDraft={setDraft} sizes={draftSizes} setSizes={setDraftSizes} onSave={save} />}
    </div>
  )
}
