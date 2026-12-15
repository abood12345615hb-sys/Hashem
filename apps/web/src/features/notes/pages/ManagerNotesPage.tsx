import { useState } from 'react'
import { createPortal } from 'react-dom'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { Eye, Plus, Printer, Save, Trash2, X } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { askConfirm } from '@/store/confirm.store'
import { usePermission } from '@/hooks/usePermission'
import { fmtDate } from '@/lib/formatters'
import { PageHeader } from '@/components/shared/PageHeader'
import { Button } from '@/components/ui/Button'
import { Field, Input, Textarea } from '@/components/ui/Field'

type Note = { id?: string; title: string; body: string; created_at?: string }
const blank: Note = { title: 'ملاحظة', body: '' }

/** ورقة الملاحظات الرسمية: للمدير والإدارة والمحاسب */
export default function ManagerNotesPage() {
  const qc = useQueryClient()
  const { can } = usePermission()
  const [f, setF] = useState<Note>(blank)
  const [busy, setBusy] = useState(false)
  const { data, error } = useQuery({ queryKey: ['manager_notes'], queryFn: async () => {
    const { data, error } = await supabase.from('manager_notes').select('*').order('updated_at', { ascending: false }).limit(200)
    if (error) throw error
    return data as Note[]
  } })
  const editable = f.id ? can('notes', 'update') : can('notes', 'create')
  const refresh = () => qc.invalidateQueries({ queryKey: ['manager_notes'] })

  const [preview, setPreview] = useState(false)

  async function save(view = false) {
    setBusy(true)
    const row = { title: f.title.trim() || 'ملاحظة', body: f.body }
    const q = f.id ? supabase.from('manager_notes').update(row).eq('id', f.id) : supabase.from('manager_notes').insert(row)
    const { data, error } = await q.select().single()
    setBusy(false)
    if (error) return toast.error(errMsg(error))
    setF(data as Note); refresh(); toast.success('تم حفظ الملاحظة')
    if (view) setPreview(true)
  }
  async function remove() {
    if (!(await askConfirm({ title: 'حذف الملاحظة', description: `حذف «${f.title}» نهائياً؟`, tone: 'danger' }))) return
    const { error } = await supabase.from('manager_notes').delete().eq('id', f.id!)
    if (error) return toast.error(errMsg(error))
    setF(blank); refresh(); toast.success('تم الحذف')
  }

  const sheet = <>
    <div>التاريخ: {fmtDate(f.created_at ?? new Date().toISOString())}</div>
    <h2 style={{ textAlign: 'center', fontWeight: 700 }}>{f.title}</h2>
    {f.body}
  </>

  return (
    <>
      <PageHeader title="ورقة الملاحظات" subtitle="تُطبع على الورقة الرسمية للشركة" />
      <div className="grid gap-4 lg:grid-cols-3">
        <aside className="card space-y-2 p-3">
          {can('notes', 'create') && <Button onClick={() => setF(blank)}><Plus className="h-4 w-4" /> ملاحظة جديدة</Button>}
          {error && <p className="text-sm text-red-600">{errMsg(error)}</p>}
          {data?.length === 0 && <p className="text-sm text-brand-300">لا توجد ملاحظات بعد</p>}
          {data?.map((n) => (
            <button key={n.id} onClick={() => setF(n)} className={`block w-full rounded-xl border p-3 text-start ${f.id === n.id ? 'border-gold-500 bg-gold-50' : 'border-cream-200'}`}>
              <b className="block truncate text-brand-800">{n.title}</b>
              <span className="text-xs text-brand-300">{fmtDate(n.created_at!)}</span>
            </button>
          ))}
        </aside>
        <section className="card space-y-3 p-4 lg:col-span-2">
          <Field label="العنوان"><Input value={f.title} readOnly={!editable} onChange={(e) => setF({ ...f, title: e.target.value })} /></Field>
          <Field label="نص الملاحظة"><Textarea rows={14} value={f.body} readOnly={!editable} onChange={(e) => setF({ ...f, body: e.target.value })} /></Field>
          <div className="flex flex-wrap gap-2">
            {editable && <Button data-hotkey="F10" onClick={() => save()} disabled={busy}><Save className="h-4 w-4" /> حفظ</Button>}
            {editable && <Button variant="secondary" onClick={() => save(true)} disabled={busy}><Eye className="h-4 w-4" /> حفظ وعرض</Button>}
            {!editable && <Button variant="secondary" onClick={() => setPreview(true)}><Eye className="h-4 w-4" /> عرض</Button>}
            <Button variant="ghost" onClick={() => window.print()}><Printer className="h-4 w-4" /> طباعة</Button>
            {f.id && can('notes', 'delete') && <Button variant="ghost" onClick={remove}><Trash2 className="h-4 w-4 text-red-500" /> حذف</Button>}
          </div>
        </section>
      </div>
      {preview && createPortal(
        <div dir="rtl" className="no-print fixed inset-0 z-50 flex flex-col bg-stone-800">
          <div className="flex items-center gap-2 bg-surface p-3">
            <Button onClick={() => window.print()}><Printer className="h-4 w-4" /> طباعة / PDF</Button>
            <Button variant="ghost" className="ms-auto" onClick={() => setPreview(false)}><X className="h-4 w-4" /> إغلاق</Button>
          </div>
          <div className="flex-1 overflow-auto p-3">
            <div className="mx-auto w-full max-w-[794px]" style={{ containerType: 'inline-size' }}>
              <div style={{ background: '#fff url(/branding/letterhead-a4.webp) top center / 100% auto repeat-y', minHeight: '141.4cqw', padding: '37cqw 8.5cqw 21cqw', whiteSpace: 'pre-wrap', overflowWrap: 'anywhere', fontSize: '2.2cqw', lineHeight: 1.9, color: '#000' }}>
                {sheet}
              </div>
            </div>
          </div>
        </div>, document.body)}
      {createPortal(
        <div id="note-print" dir="rtl">
          <style>{`#note-print{display:none}
@media print{@page{size:A4;margin:0}html,body{margin:0!important;padding:0!important;min-height:0!important;background:#fff!important}
body>*:not(#note-print){display:none!important}#note-print{display:block;color:#000;-webkit-print-color-adjust:exact;print-color-adjust:exact}
#note-print img{position:fixed;top:0;left:0;width:100%;height:99.8vh}#note-print table{position:relative;width:100%}}`}</style>
          <img src="/branding/letterhead-a4.webp" alt="" />
          <table>
            <thead><tr><td style={{ height: '26vh' }} /></tr></thead>
            <tfoot><tr><td style={{ height: '14vh' }} /></tr></tfoot>
            <tbody><tr><td style={{ padding: '0 8.5%', whiteSpace: 'pre-wrap', overflowWrap: 'anywhere', fontSize: '13pt', lineHeight: 1.9 }}>{sheet}</td></tr></tbody>
          </table>
        </div>, document.body)}
    </>
  )
}
