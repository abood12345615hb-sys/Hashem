import { useCallback, useState } from 'react'
import { Modal } from '@/components/ui/Modal'
import { HOTKEYS } from '@/features/actions/catalog'
import { usePermission } from '@/hooks/usePermission'
import { useGlobalShortcuts } from '@/hooks/useGlobalShortcuts'

export function ShortcutHelpModal({ open, onClose }: { open: boolean; onClose: () => void }) {
  const { can } = usePermission()
  const [q, setQ] = useState('')
  const list = HOTKEYS.filter((h) => (!h.module || can(h.module, h.action)) && `${h.key} ${h.label}`.toLowerCase().includes(q.trim().toLowerCase()))
  return (
    <Modal open={open} onClose={onClose} title="اختصارات لوحة المفاتيح">
      <input autoFocus className="input mb-3" placeholder="ابحث عن اختصار" value={q} onChange={(e) => setQ(e.target.value)} />
      {(['التنقل', 'العمليات', 'مساحة العمل'] as const).map((g) => {
        const items = list.filter((h) => h.group === g)
        return !!items.length && <div key={g} className="mb-3">
          <h4 className="mb-1 font-bold text-brand-800">{g}</h4>
          {items.map((h) => <div key={h.key} className="flex justify-between gap-3 py-1.5 text-sm"><span>{h.label}</span><kbd dir="ltr" className="rounded border border-cream-400 bg-cream-100 px-2 text-xs font-bold">{h.key}</kbd></div>)}
        </div>
      })}
    </Modal>
  )
}

/** يُثبَّت مرة واحدة في كل تخطيط */
export function GlobalShortcuts() {
  const [open, setOpen] = useState(false)
  const show = useCallback(() => setOpen(true), [])
  useGlobalShortcuts(show)
  return <ShortcutHelpModal open={open} onClose={() => setOpen(false)} />
}
