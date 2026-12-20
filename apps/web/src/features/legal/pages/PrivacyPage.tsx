import { useState } from 'react'
import { Link } from 'react-router-dom'
import { ArrowRight } from 'lucide-react'
import clsx from 'clsx'
import { getLang, type Lang } from '@/lib/i18n'
import { PRIVACY, PRIVACY_UPDATED } from '@/i18n/legal/privacy'

/** صفحة عامة (بدون تسجيل دخول): رابطها في App Store Connect وفي شاشة الدخول وقائمة الحساب */
export default function PrivacyPage() {
  const [lang, setLang] = useState<Lang>(getLang())
  const d = PRIVACY[lang]
  return (
    <div dir={lang === 'ar' ? 'rtl' : 'ltr'} lang={lang} className="min-h-[100dvh] bg-cream-50 px-4 py-8 text-brand-900">
      <article className="mx-auto max-w-3xl">
        <div className="mb-6 flex items-center justify-between gap-3">
          <Link to="/" className="flex items-center gap-1 text-sm text-brand-600 hover:underline">
            <ArrowRight className={clsx('h-4 w-4', lang === 'en' && 'rotate-180')} />{lang === 'ar' ? 'الرجوع' : 'Back'}
          </Link>
          <div className="flex rounded-full border border-cream-300 bg-surface p-0.5 text-sm">
            {(['ar', 'en'] as const).map((l) => (
              <button key={l} type="button" onClick={() => setLang(l)}
                className={clsx('rounded-full px-3 py-1', lang === l ? 'bg-brand-700 text-white' : 'text-brand-600')}>
                {l === 'ar' ? 'العربية' : 'English'}
              </button>
            ))}
          </div>
        </div>
        <h1 className="text-2xl font-bold">{d.title}</h1>
        <p className="mt-1 text-sm text-brand-500">{d.updated}: {PRIVACY_UPDATED}</p>
        <p className="mt-5 leading-relaxed">{d.intro}</p>
        {d.sections.map((s) => (
          <section key={s.h} className="mt-6">
            <h2 className="mb-2 text-lg font-bold text-brand-800">{s.h}</h2>
            <ul className="list-disc space-y-1.5 ps-5 leading-relaxed">
              {s.p.map((x) => <li key={x}>{x}</li>)}
            </ul>
          </section>
        ))}
      </article>
    </div>
  )
}
