import { useEffect, useRef } from 'react'

/**
 * إغلاق القائمة المنسدلة بالضغط خارجها أو بزر Esc.
 * الشريط العلوي يستخدم backdrop-filter، فطبقة «fixed inset-0» داخله تغطي الشريط وحده لا الشاشة؛ لذلك نستمع على المستند.
 */
export function useDismiss<T extends HTMLElement>(open: boolean, close: () => void) {
  const ref = useRef<T>(null)
  const fn = useRef(close)
  fn.current = close
  useEffect(() => {
    if (!open) return
    const down = (e: PointerEvent) => { if (ref.current && !ref.current.contains(e.target as Node)) fn.current() }
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape') fn.current() }
    document.addEventListener('pointerdown', down)
    document.addEventListener('keydown', key)
    return () => { document.removeEventListener('pointerdown', down); document.removeEventListener('keydown', key) }
  }, [open])
  return ref
}
