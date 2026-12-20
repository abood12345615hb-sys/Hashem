import { useMemo, useState } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { Send, Users, UserCheck, Shield, GitBranch, Search, Check } from 'lucide-react'
import clsx from 'clsx'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { askConfirm } from '@/store/confirm.store'
import { useBranches } from '@/hooks/useLookups'
import { useAuth } from '@/store/auth.store'
import { fmtDateTime } from '@/lib/formatters'
import { Button } from '@/components/ui/Button'
import { Field, Input, Textarea } from '@/components/ui/Field'

type Target = 'all' | 'managers' | 'roles' | 'branches' | 'users'
type Person = { id: string; full_name: string; role: { code: string; name: string } | null; branch: { name: string } | null }

const MANAGER_ROLES = ['branch_manager', 'warehouse_manager', 'head_office']
const TARGETS: { k: Target; l: string; hint: string; i: typeof Users }[] = [
  { k: 'all', l: 'جميع الموظفين', hint: 'كل الحسابات النشطة', i: Users },
  { k: 'managers', l: 'المدراء', hint: 'مدراء الفروع والمخزن والإدارة الرئيسية', i: UserCheck },
  { k: 'roles', l: 'حسب الدور', hint: 'اختر دوراً أو أكثر', i: Shield },
  { k: 'branches', l: 'حسب الفرع', hint: 'كل موظفي الفروع المختارة', i: GitBranch },
  { k: 'users', l: 'موظفون محددون', hint: 'اختر بالاسم', i: Search },
]
const TARGET_LABEL: Record<Target, string> = { all: 'جميع الموظفين', managers: 'المدراء', roles: 'أدوار محددة', branches: 'فروع محددة', users: 'موظفون محددون' }

/** إرسال إشعار من مدير النظام — يصل لجرس الإشعارات وللهاتف/المتصفح حتى والتطبيق مغلق */
export function BroadcastTab() {
  const qc = useQueryClient()
  const [title, setTitle] = useState('')
  const [body, setBody] = useState('')
  const [target, setTarget] = useState<Target>('all')
  const [ids, setIds] = useState<Set<string>>(new Set())
  const [important, setImportant] = useState(false)
  const [q, setQ] = useState('')
  const [busy, setBusy] = useState(false)

  const branches = useBranches()
  const roles = useQuery({
    queryKey: ['roles-lite'],
    queryFn: async () => {
      const { data, error } = await supabase.from('roles').select('id,code,name').order('name')
      if (error) throw error
      return data ?? []
    },
  })
  const people = useQuery({
    queryKey: ['broadcast-people'],
    queryFn: async () => {
      const { data, error } = await supabase.from('profiles')
        .select('id,full_name,branch_id,role_id,role:roles(code,name),branch:branches(name)').eq('is_active', true).order('full_name')
      if (error) throw error
      return (data ?? []) as unknown as (Person & { branch_id: string | null; role_id: string })[]
    },
  })
  const history = useQuery({
    queryKey: ['admin-broadcasts'],
    queryFn: async () => {
      const { data, error } = await supabase.from('admin_broadcasts')
        .select('id,title,body,target,recipients,priority,created_at').order('created_at', { ascending: false }).limit(30)
      if (error) throw error
      return data ?? []
    },
  })

  const myId = useAuth((st) => st.profile?.id)
  const list = people.data ?? []
  // عدد المستلمين المتوقع (المرسل نفسه لا يُرسل له) — نفس منطق الخادم
  const count = useMemo(() => list.filter((p) => p.id !== myId && (
    target === 'all' ? true
      : target === 'managers' ? MANAGER_ROLES.includes(p.role?.code ?? '')
      : target === 'roles' ? ids.has(p.role_id)
      : target === 'branches' ? !!p.branch_id && ids.has(p.branch_id)
      : ids.has(p.id))).length, [list, target, ids, myId])

  const toggle = (id: string) => setIds((s) => { const n = new Set(s); n.has(id) ? n.delete(id) : n.add(id); return n })
  const pick = (t: Target) => { setTarget(t); setIds(new Set()); setQ('') }

  const options: { id: string; label: string; sub?: string }[] =
    target === 'roles' ? (roles.data ?? []).map((r) => ({ id: r.id, label: r.name }))
      : target === 'branches' ? (branches.data ?? []).filter((b) => b.is_active).map((b) => ({ id: b.id, label: b.name, sub: b.is_kiosk ? 'بوث' : undefined }))
      : target === 'users' ? list.filter((p) => p.id !== myId).map((p) => ({ id: p.id, label: p.full_name, sub: [p.role?.name, p.branch?.name].filter(Boolean).join(' · ') }))
      : []
  const shown = q ? options.filter((o) => (o.label + ' ' + (o.sub ?? '')).includes(q.trim())) : options

  const send = async () => {
    if (!title.trim()) { toast.error('اكتب عنوان الإشعار'); return }
    if (['roles', 'branches', 'users'].includes(target) && ids.size === 0) { toast.error('اختر المستلمين'); return }
    const ok = await askConfirm({
      title: 'إرسال الإشعار؟',
      description: `سيصل «${title.trim()}» إلى ${TARGET_LABEL[target]} — تقريباً ${count} مستخدم، على جرس الإشعارات وعلى أجهزتهم.`,
      confirmLabel: 'إرسال', tone: 'brand',
    })
    if (!ok) return
    setBusy(true)
    try {
      const { data, error } = await supabase.rpc('fn_admin_broadcast', {
        p_title: title.trim(), p_body: body.trim() || null, p_target: target,
        p_ids: [...ids], p_priority: important ? 'important' : 'normal',
      })
      if (error) throw error
      toast.success(`تم الإرسال إلى ${(data as { recipients: number }).recipients} مستخدم`)
      setTitle(''); setBody(''); setIds(new Set()); setImportant(false)
      qc.invalidateQueries({ queryKey: ['admin-broadcasts'] })
    } catch (e) {
      toast.error(errMsg(e))
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="space-y-5">
      <div className="card space-y-4 p-5">
        <div>
          <h2 className="text-lg font-bold text-brand-800">إرسال إشعار</h2>
          <p className="text-sm text-brand-500">يصل للمستلمين في جرس الإشعارات، وعلى هواتفهم ومتصفحاتهم حتى والتطبيق مغلق (لمن فعّل الإشعارات). للتنبيهات المتعلقة بالعمل فقط، لا للإعلانات أو العروض.</p>
        </div>

        <div className="grid gap-2 sm:grid-cols-2 xl:grid-cols-5">
          {TARGETS.map((t) => (
            <button key={t.k} type="button" onClick={() => pick(t.k)}
              className={clsx('flex flex-col items-start gap-1 rounded-xl border p-3 text-start transition',
                target === t.k ? 'border-brand-700 bg-brand-50 ring-1 ring-brand-700' : 'border-cream-300 hover:bg-cream-100')}>
              <span className="flex items-center gap-2 text-sm font-semibold text-brand-800"><t.i className="h-4 w-4" />{t.l}</span>
              <span className="text-xs text-brand-500">{t.hint}</span>
            </button>
          ))}
        </div>

        {options.length > 0 && (
          <div className="rounded-xl border border-cream-300">
            <div className="flex items-center gap-2 border-b border-cream-200 p-2">
              <Search className="h-4 w-4 text-stone-400" />
              <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="بحث..." className="w-full bg-transparent text-sm outline-none" />
              <span className="whitespace-nowrap text-xs text-brand-500">المختار: {ids.size}</span>
            </div>
            <div className="max-h-64 divide-y divide-cream-100 overflow-y-auto">
              {shown.map((o) => (
                <button key={o.id} type="button" onClick={() => toggle(o.id)} className="flex w-full items-center gap-3 px-3 py-2 text-start hover:bg-cream-100">
                  <span className={clsx('flex h-5 w-5 shrink-0 items-center justify-center rounded border', ids.has(o.id) ? 'border-brand-700 bg-brand-700 text-white' : 'border-cream-400')}>
                    {ids.has(o.id) && <Check className="h-3.5 w-3.5" />}
                  </span>
                  <span className="min-w-0">
                    <span className="block truncate text-sm">{o.label}</span>
                    {o.sub && <span className="block truncate text-xs text-stone-400">{o.sub}</span>}
                  </span>
                </button>
              ))}
              {!shown.length && <div className="p-4 text-center text-sm text-stone-400">لا نتائج</div>}
            </div>
          </div>
        )}

        <Field label="العنوان *">
          <Input value={title} maxLength={120} onChange={(e) => setTitle(e.target.value)} placeholder="مثال: اجتماع المدراء غداً الساعة 10 صباحاً" />
        </Field>
        <Field label="نص الإشعار" hint={`${body.length} / 1000`}>
          <Textarea value={body} maxLength={1000} rows={4} onChange={(e) => setBody(e.target.value)} />
        </Field>
        <label className="flex items-center gap-2 text-sm">
          <input type="checkbox" checked={important} onChange={(e) => setImportant(e.target.checked)} />
          إشعار مهم (يظهر بتنبيه مميز)
        </label>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-cream-200 pt-4">
          <span className="text-sm text-brand-600">المستلمون المتوقعون: <b>{people.isLoading ? '…' : count}</b></span>
          <Button onClick={send} loading={busy} disabled={busy}><Send className="h-4 w-4" /> إرسال</Button>
        </div>
      </div>

      <div className="card p-5">
        <h3 className="mb-3 font-bold text-brand-800">آخر الإشعارات المرسلة</h3>
        {!history.data?.length && <p className="text-sm text-stone-400">لم تُرسل إشعارات بعد</p>}
        <div className="divide-y divide-cream-200">
          {history.data?.map((h) => (
            <div key={h.id} className="py-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <b className={clsx('text-sm', h.priority === 'important' && 'text-red-700')}>{h.title}</b>
                <span className="text-xs text-stone-400">{fmtDateTime(h.created_at)}</span>
              </div>
              {h.body && <p className="mt-1 whitespace-pre-line text-xs text-brand-500">{h.body}</p>}
              <p className="mt-1 text-xs text-brand-600">{TARGET_LABEL[h.target as Target] ?? h.target} · {h.recipients} مستلم</p>
            </div>
          ))}
        </div>
      </div>
    </div>
  )
}
