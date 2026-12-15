import { useEffect } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { useQueryClient } from '@tanstack/react-query'
import { HOTKEYS } from '@/features/actions/catalog'
import { useWorkspace, type PaneCount } from '@/store/workspace.store'
import { usePermission } from '@/hooks/usePermission'

const visible = (el: Element) => el.getClientRects().length > 0

export function useGlobalShortcuts(openHelp: () => void) {
  const nav = useNavigate()
  const { pathname } = useLocation()
  const qc = useQueryClient()
  const { can } = usePermission()

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const ws = useWorkspace.getState()
      const dialog = !!document.querySelector('[role="dialog"]')
      const onHome = pathname === '/workspace'

      if (e.key === 'Escape') { if (!dialog && ws.maximized !== null) ws.setMaximized(null); return }

      if (e.altKey && !e.ctrlKey && !e.metaKey && !e.shiftKey) {
        const n = ({ Digit2: 2, Digit3: 3, Digit4: 4 } as Record<string, PaneCount>)[e.code]
        if (e.code !== 'KeyH' && !n) return
        e.preventDefault()
        if (dialog || !can('dashboard')) return
        if (n) ws.update({ count: n })
        nav(n ? '/workspace' : '/')
        return
      }

      if (e.ctrlKey || e.metaKey || e.altKey || e.shiftKey || !/^F([1-9]|10)$/.test(e.key)) return
      e.preventDefault()   // يمنع مساعدة وبحث المتصفح وإعادة التحميل
      if (e.repeat) return
      // لا تنقّل ولا تأكيد دفع من لوحة المفاتيح أثناء وجود نافذة مفتوحة
      if (dialog) return
      if (e.key === 'F1') return openHelp()
      if (e.key === 'F5') { if (onHome) ws.refresh(ws.active); void qc.invalidateQueries(); return }
      if (e.key === 'F6') {
        if (!onHome) return
        const next = (ws.active + 1) % ws.prefs.count
        ws.setActive(next)
        if (ws.maximized !== null) ws.setMaximized(next)
        document.querySelector<HTMLElement>(`[data-pane="${next}"]`)?.focus()
        return
      }
      if (e.key === 'F10') {
        const scope = (onHome && document.querySelector(`[data-pane="${ws.active}"]`)) || document
        Array.from(scope.querySelectorAll<HTMLButtonElement>('[data-hotkey="F10"]')).find((b) => !b.disabled && visible(b))?.click()
        return
      }
      const h = HOTKEYS.find((x) => x.key === e.key)
      if (!h?.to || (h.module && !can(h.module, h.action))) return
      if (e.key === 'F2') {
        const pane = document.querySelector<HTMLElement>('[data-view="pos"]')
        if (pane) { ws.setActive(Number(pane.dataset.pane)); pane.scrollIntoView({ block: 'nearest' }); pane.focus(); return }
      }
      nav(h.to)
      if (e.key === 'F3') setTimeout(() => document.querySelector<HTMLInputElement>('[data-pos-search]')?.focus(), 300)
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [nav, pathname, qc, can, openHelp])
}
