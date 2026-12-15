import { useEffect, useState } from 'react'
import { createPortal } from 'react-dom'
import { ArrowDown, ArrowUp, Check, Plus, Search, X } from 'lucide-react'
import clsx from 'clsx'
import { ACTION_GROUPS, type ActionItem } from '@/features/actions/catalog'
import { Button } from '@/components/ui/Button'

const MAX = 8
const SIZE_NAMES = { s: 'صغير', m: 'متوسط', l: 'كبير' } as const
type Size = keyof typeof SIZE_NAMES

/** شاشة تخصيص الاختصارات بكامل الصفحة */
export function CustomizeScreen({ all, draft, setDraft, sizes, setSizes, onSave }: {
  all: ActionItem[]; draft: string[]; setDraft: (d: string[] | null) => void
  sizes: Record<string, Size>; setSizes: (s: Record<string, Size>) => void; onSave: () => Promise<unknown>
}) {
  const [q, setQ] = useState('')
  const [busy, setBusy] = useState(false)
  useEffect(() => {
    const prev = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    return () => { document.body.style.overflow = prev }
  }, [])

  const toggle = (l: string) => {
    if (draft.includes(l)) setDraft(draft.filter((x) => x !== l))
    else if (draft.length < MAX) setDraft([...draft, l])
  }
  const move = (i: number, by: number) => { const n = [...draft]; [n[i], n[i + by]] = [n[i + by], n[i]]; setDraft(n) }
  const groups = ACTION_GROUPS.map((g) => ({
    title: g.title,
    items: g.items.filter((i) => all.includes(i) && (i.label + ' ' + i.desc).includes(q.trim())),
  })).filter((g) => g.items.length)

  return createPortal(
    <div dir="rtl" role="dialog" aria-modal="true" aria-label="تخصيص الاختصارات" className="fixed inset-0 z-50 flex flex-col bg-cream-100 text-brand-900">
      <header className="flex items-center gap-3 bg-gradient-to-l from-brand-800 to-brand-950 px-4 py-3 text-cream-100">
        <div className="flex-1">
          <h2 className="text-lg font-bold">تخصيص الاختصارات</h2>
          <p className="text-xs text-gold-200">اخترت {draft.length} من {MAX}</p>
        </div>
        <button aria-label="إغلاق" onClick={() => setDraft(null)} className="rounded-xl p-2 hover:bg-white/10"><X className="h-6 w-6" /></button>
      </header>

      <div className="flex-1 overflow-y-auto overscroll-contain">
        <div className="mx-auto max-w-6xl gap-6 p-4 lg:grid lg:grid-cols-3">
          <section className="mb-6">
            <h3 className="mb-2 font-bold">ترتيب الصفحة الرئيسية</h3>
            {!draft.length && <p className="rounded-2xl border border-dashed border-cream-400 p-4 text-sm">اختر من القائمة. إن تركتها فارغة تظهر الاختصارات الافتراضية.</p>}
            <ol className="space-y-2">
              {draft.map((l, i) => {
                const a = all.find((x) => x.label === l)!
                return (
                  <li key={l} className="card p-3">
                    <div className="flex items-center gap-2">
                      <a.icon className="h-5 w-5 text-gold-600" />
                      <span className="flex-1 font-semibold">{l}</span>
                      <button aria-label={`تقديم ${l}`} disabled={!i} onClick={() => move(i, -1)} className="rounded-lg p-2 disabled:opacity-25"><ArrowUp className="h-4 w-4" /></button>
                      <button aria-label={`تأخير ${l}`} disabled={i === draft.length - 1} onClick={() => move(i, 1)} className="rounded-lg p-2 disabled:opacity-25"><ArrowDown className="h-4 w-4" /></button>
                      <button aria-label={`إزالة ${l}`} onClick={() => toggle(l)} className="rounded-lg p-2 text-red-600"><X className="h-4 w-4" /></button>
                    </div>
                    <div className="seg mt-2 w-full">
                      {(Object.keys(SIZE_NAMES) as Size[]).map((k) => <button key={k} className="flex-1" data-on={(sizes[l] ?? 'm') === k} onClick={() => setSizes({ ...sizes, [l]: k })}>{SIZE_NAMES[k]}</button>)}
                    </div>
                  </li>
                )
              })}
            </ol>
          </section>

          <section className="lg:col-span-2">
            <label className="relative mb-4 block">
              <Search className="absolute start-3 top-3 h-4 w-4 text-brand-400" />
              <input className="input ps-10" placeholder="ابحث عن إجراء" value={q} onChange={(e) => setQ(e.target.value)} />
            </label>
            {!groups.length && <p className="text-sm">لا يوجد إجراء بهذا الاسم.</p>}
            {groups.map((g) => (
              <div key={g.title} className="mb-5">
                <h3 className="mb-2 font-bold">{g.title}</h3>
                <div className="grid grid-cols-2 gap-2 md:grid-cols-3">
                  {g.items.map((a) => {
                    const on = draft.includes(a.label)
                    return (
                      <button key={a.label} aria-pressed={on} disabled={!on && draft.length >= MAX} onClick={() => toggle(a.label)}
                        className={clsx('flex flex-col items-start gap-1 rounded-2xl border p-3 text-start transition disabled:opacity-40', on ? 'border-gold-500 bg-gold-50' : 'border-cream-300 bg-surface')}>
                        <span className="flex w-full justify-between">
                          <a.icon className="h-6 w-6 text-gold-600" />
                          {on ? <Check className="h-5 w-5 text-emerald-700" /> : <Plus className="h-5 w-5 text-brand-300" />}
                        </span>
                        <span className="text-sm font-bold">{a.label}</span>
                        <span className="text-xs text-brand-400">{a.desc}</span>
                      </button>
                    )
                  })}
                </div>
              </div>
            ))}
          </section>
        </div>
      </div>

      <footer className="pb-safe flex gap-2 border-t border-cream-300 bg-surface p-3">
        <Button className="flex-1" disabled={busy} onClick={async () => { setBusy(true); await onSave(); setBusy(false) }}>حفظ التخصيص</Button>
        <Button variant="ghost" onClick={() => setDraft(null)}>إلغاء</Button>
      </footer>
    </div>, document.body)
}
