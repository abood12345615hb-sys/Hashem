import { useEffect } from 'react'
import { useBranding } from '@/hooks/useLookups'

/** يطبّق هوية الشركة المخزنة في القاعدة على المتصفح: أيقونة التبويب وأيقونة الشاشة الرئيسية واسم التبويب */
export function BrandingEffects() {
  const { data } = useBranding()
  const logo = data?.logo_url || null
  const name = data?.name || null
  useEffect(() => {
    const links = Array.from(document.querySelectorAll<HTMLLinkElement>('link[rel="icon"], link[rel="apple-touch-icon"]'))
    links.forEach((l) => { if (!l.dataset.orig) l.dataset.orig = l.getAttribute('href') ?? '' })
    links.forEach((l) => {
      if (logo) { l.setAttribute('href', logo); l.removeAttribute('type') }
      else if (l.dataset.orig) l.setAttribute('href', l.dataset.orig)
    })
  }, [logo])
  useEffect(() => { if (name) document.title = name }, [name])
  return null
}
