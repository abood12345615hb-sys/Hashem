import { useEffect } from 'react'
import { Outlet } from 'react-router-dom'
import { useBranding } from '@/hooks/useLookups'
import { LangToggle } from '@/components/shared/LangToggle'
import { ThemeToggle } from '@/components/shared/ThemeToggle'

/** شاشة الدخول: منصّة داكنة بزخرفة النجمة الثمانية (الخاتم) ترتسم مرة واحدة عند الفتح، ونموذج على سطح هادئ.
 *  اللوحة الداكنة ثابتة في الوضعين؛ جهة النموذج تتبع الوضع. */
const STAR_SCALES = [1, 0.8, 0.6, 0.4]
const sq = (r: number) => `${-r},${-r} ${r},${-r} ${r},${r} ${-r},${r}`

function Khatam({ className = '' }: { className?: string }) {
  return (
    <svg viewBox="-210 -210 420 420" className={className} aria-hidden="true" fill="none">
      <defs>
        <linearGradient id="kg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stopColor="#f1de91" /><stop offset=".55" stopColor="#c9a24b" /><stop offset="1" stopColor="#856623" /></linearGradient>
      </defs>
      <g stroke="url(#kg)" strokeWidth="1.1" strokeLinejoin="round">
        {[200, 168].map((r, i) => <circle key={r} r={r} pathLength={1} className="draw" style={{ animationDelay: `${i * 160}ms` }} opacity={i ? 0.45 : 0.8} />)}
        {STAR_SCALES.map((k, i) => (
          <g key={k}>
            <polygon points={sq(120 * k + 18)} pathLength={1} className="draw" style={{ animationDelay: `${300 + i * 220}ms` }} opacity={0.95 - i * 0.12} />
            <polygon points={sq(120 * k + 18)} transform="rotate(45)" pathLength={1} className="draw" style={{ animationDelay: `${420 + i * 220}ms` }} opacity={0.95 - i * 0.12} />
          </g>
        ))}
        <circle r="9" fill="url(#kg)" stroke="none" className="draw-fade" />
      </g>
    </svg>
  )
}

export function AuthLayout() {
  const { data: company } = useBranding()
  const name = company?.name || 'هاشم للطيب والعطور'
  useEffect(() => { document.title = name }, [name])
  const mark = company?.logo_url
    ? <img src={company.logo_url} className="h-full w-full rounded-[inherit] bg-white object-contain p-1" alt="" />
    : <span>{name.trim().charAt(0)}</span>

  return (
    <div className="grid min-h-screen lg:grid-cols-[1.08fr_1fr]">
      {/* منصّة الهوية */}
      <aside className="relative hidden overflow-hidden bg-brand-950 text-cream-100 lg:flex lg:flex-col lg:justify-between lg:p-12">
        <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(900px_600px_at_70%_45%,rgba(201,162,75,.16),transparent_62%),linear-gradient(160deg,#2e2014_0%,#160e08_55%,#0f0905_100%)]" />
        <Khatam className="pointer-events-none absolute -end-[18%] top-1/2 w-[92%] -translate-y-1/2 opacity-[.55]" />
        <div className="pointer-events-none absolute inset-y-0 start-0 w-px bg-gradient-to-b from-transparent via-gold-500/50 to-transparent" />

        <header className="relative flex items-center gap-3">
          <div className="flex h-12 w-12 items-center justify-center rounded-xl bg-gradient-to-br from-gold-300 to-gold-600 text-2xl font-bold text-brand-950 shadow-gold">{mark}</div>
          <span className="text-sm font-semibold tracking-wide text-gold-300">{name}</span>
        </header>

        <div className="relative max-w-lg">
          <h1 className="text-[3.4rem] font-bold leading-[1.15] text-cream-50">
            <span className="gold-text">{name}</span>
          </h1>
          <div className="my-6 h-px w-28 bg-gradient-to-l from-gold-400 to-transparent" />
          <p className="max-w-sm text-[15px] leading-8 text-cream-300/90">
            إدارة الفروع والمخزون والمبيعات والحسابات والموظفين، في منصة واحدة بأناقة العود.
          </p>
          <ul className="mt-9 space-y-3 text-sm text-cream-200">
            {['فروع وبوثات ومخزن رئيسي بمتابعة لحظية', 'صلاحيات دقيقة وسجل عمليات كامل', 'تقارير مالية وضريبية جاهزة للطباعة'].map((t) => (
              <li key={t} className="flex items-center gap-3"><span className="h-1.5 w-1.5 rotate-45 bg-gold-400" />{t}</li>
            ))}
          </ul>
        </div>

        <footer className="relative text-xs text-cream-400/60">© {new Date().getFullYear()} {name}</footer>
      </aside>

      {/* النموذج */}
      <main className="relative flex items-center justify-center bg-cream-100 p-5 sm:p-10">
        <div className="absolute end-4 top-4 flex items-center gap-1 sm:end-8 sm:top-6">
          <ThemeToggle /><LangToggle />
        </div>
        <div className="w-full max-w-xl pt-10 lg:pt-0">
          <div className="mb-7 text-center lg:hidden">
            <div className="mx-auto mb-3 flex h-16 w-16 items-center justify-center rounded-2xl bg-gradient-to-br from-gold-300 to-gold-600 text-3xl font-bold text-brand-950 shadow-gold">{mark}</div>
            <h1 className="text-2xl font-bold text-brand-800">{name}</h1>
          </div>
          <div className="card p-6 shadow-lux sm:p-9">
            <Outlet />
          </div>
        </div>
      </main>
    </div>
  )
}
