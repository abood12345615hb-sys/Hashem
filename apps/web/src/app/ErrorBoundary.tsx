import { Component, type ErrorInfo, type ReactNode } from 'react'

declare const __APP_VERSION__: string

/** بيانات محلية قد تكون تالفة أو من إصدار سابق: تُمسح عند «إصلاح». معرّف الجهاز وطابور المبيعات غير المرفوعة لا يُمسّان. */
function repair() {
  try {
    for (const k of Object.keys(localStorage)) if (!/device/i.test(k) && !/^sb-.*-auth-token$/.test(k)) localStorage.removeItem(k)
    sessionStorage.clear()
  } catch { /* التخزين غير متاح */ }
  void import('@/lib/offline').then((m) => m.clearOfflineCache()).catch(() => {}).finally(() => { location.href = '/' })
}

/** يمنع الشاشة البيضاء: أي خطأ غير متوقع يظهر كرسالة مفهومة، والتفاصيل التقنية مطوية للدعم فقط */
export class ErrorBoundary extends Component<{ children: ReactNode }, { error: Error | null }> {
  state = { error: null as Error | null }
  static getDerivedStateFromError(error: Error) { return { error } }
  componentDidCatch(error: Error, info: ErrorInfo) { console.error('[ErrorBoundary]', error, info.componentStack) }

  render() {
    if (!this.state.error) return this.props.children
    const btn = { padding: '10px 20px', borderRadius: 10, cursor: 'pointer', font: 'inherit' }
    return (
      <div dir={document.documentElement.dir || 'rtl'} style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24, background: '#faf6ee', color: '#2e2014', fontFamily: 'sans-serif' }}>
        <div style={{ maxWidth: 520, width: '100%', background: '#fff', border: '1px solid #e8d9b5', borderRadius: 16, padding: 28 }}>
          <h1 style={{ margin: 0, fontSize: 20 }}>توقفت هذه الصفحة</h1>
          <p style={{ color: '#6b5a45', lineHeight: 1.8 }}>اضغط «إعادة التحميل». إن عادت المشكلة اضغط «إصلاح» لمسح الملفات المؤقتة على هذا الجهاز — بياناتك في الخادم لا تتأثر.</p>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <button onClick={() => location.reload()} style={{ ...btn, border: 0, background: '#2e2014', color: '#fff' }}>إعادة التحميل</button>
            <button onClick={repair} style={{ ...btn, border: '1px solid #c9a24b', background: '#fff', color: '#2e2014' }}>إصلاح</button>
          </div>
          <details style={{ marginTop: 16, fontSize: 12, color: '#6b5a45' }}>
            <summary style={{ cursor: 'pointer' }}>تفاصيل للدعم الفني</summary>
            <pre dir="ltr" style={{ background: '#f5efe2', padding: 12, borderRadius: 10, whiteSpace: 'pre-wrap', wordBreak: 'break-word' }}>{`v${__APP_VERSION__} ${location.pathname}\n${this.state.error?.message ?? this.state.error}`}</pre>
          </details>
        </div>
      </div>
    )
  }
}
