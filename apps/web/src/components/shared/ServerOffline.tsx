import { RefreshCw, WifiOff } from 'lucide-react'

/** تعذر الوصول إلى الخادم: رسالة بلا رموز تقنية، مع إعادة المحاولة */
export function ServerOffline({ onRetry, busy }: { onRetry: () => void; busy: boolean }) {
  return (
    <div role="alert" className="flex items-center gap-3 rounded-xl border border-amber-300 bg-amber-50 p-3 text-sm text-amber-900">
      <WifiOff className="h-5 w-5 shrink-0" />
      <div className="flex-1"><b className="block">تعذر الاتصال بالخادم</b>تأكد من اتصال الإنترنت وتاريخ الجهاز. يعيد البرنامج المحاولة تلقائياً.</div>
      <button type="button" onClick={onRetry} disabled={busy} aria-label="إعادة المحاولة" className="rounded-lg p-2 hover:bg-amber-100"><RefreshCw className={`h-4 w-4 ${busy ? 'animate-spin' : ''}`} /></button>
    </div>
  )
}
