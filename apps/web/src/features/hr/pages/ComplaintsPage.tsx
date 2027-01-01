import { useState } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { CheckCircle2, Eye, FileText, Hourglass, XCircle } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { withEmployees } from '@/lib/employeeNames'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { useAuth } from '@/store/auth.store'
import { usePermission } from '@/hooks/usePermission'
import { fmtDate, toISODate } from '@/lib/formatters'
import { COMPLAINT_STATUS } from '@/lib/status'
import { PageHeader } from '@/components/shared/PageHeader'
import { DataTable, type Column } from '@/components/data/DataTable'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { StatusBadge } from '@/components/ui/Badge'
import { Field, Select, Textarea } from '@/components/ui/Field'
import { LArea, LF, LetterModal, LetterNote } from '../components/Letter'
import { useMyLetterInfo } from '../hooks'

const DEFAULT_DETAILS = 'لقيامه باستخدام ألفاظ وعبارات غير لائقة بحقي أثناء الدوام الرسمي، وبما يتعارض مع قواعد السلوك الوظيفي ويؤثر سلباً في بيئة العمل.'

interface Draft { addressed_to: string; subject: string; against_name: string; details: string; job_title: string; department: string; date: string }

/** الشكاوى: كل موظف يعبّئ نموذج الشكوى الرسمي ويرسله للمدراء، والمدير يطّلع ويقرّر ويطبع */
export default function ComplaintsPage() {
  const qc = useQueryClient()
  const { can } = usePermission()
  const employeeId = useAuth((s) => s.profile?.employee_id)
  const me = useMyLetterInfo()
  const [status, setStatus] = useState('open')
  const [busy, setBusy] = useState(false)
  const [letter, setLetter] = useState<null | { editable: boolean; name: string; d: Draft }>(null)
  const [decide, setDecide] = useState<null | { row: any; status: 'reviewing' | 'resolved' | 'rejected'; note: string }>(null)
  const manager = can('complaints', 'approve')

  const { data, isLoading } = useQuery({
    queryKey: ['complaints', status],
    queryFn: async () => {
      let q = supabase.from('complaints').select('*, employee:employees!employee_id(full_name)').order('created_at', { ascending: false }).limit(300)
      if (status === 'open') q = q.in('status', ['pending', 'reviewing'])
      else if (status !== 'all') q = q.eq('status', status)
      const { data, error } = await q
      if (error) throw error
      return withEmployees(data ?? [])
    },
  })
  const refresh = () => qc.invalidateQueries({ queryKey: ['complaints'] })

  const blank = (): Draft => ({ addressed_to: '', subject: 'شكوى', against_name: '', details: DEFAULT_DETAILS, job_title: me.jobTitle, department: me.department, date: toISODate(new Date()) })
  const send = async () => {
    if (!letter) return
    const d = letter.d
    if (!d.against_name.trim()) return toast.error('اكتب اسم الموظف المشكو بحقه')
    if (!d.details.trim()) return toast.error('اكتب تفاصيل الشكوى')
    setBusy(true)
    const { error } = await supabase.rpc('fn_submit_complaint', { p: { addressed_to: d.addressed_to, subject: d.subject, against_name: d.against_name, details: d.details, job_title: d.job_title, department: d.department } })
    setBusy(false)
    if (error) return toast.error(errMsg(error))
    toast.success('تم إرسال الشكوى إلى المدراء'); setLetter(null); setStatus('open'); refresh()
  }
  const submitDecision = async () => {
    if (!decide) return
    setBusy(true)
    const { error } = await supabase.rpc('fn_decide_complaint', { p_id: decide.row.id, p_status: decide.status, p_note: decide.note || null })
    setBusy(false)
    if (error) return toast.error(errMsg(error))
    toast.success('تم تحديث حالة الشكوى'); setDecide(null); refresh()
  }
  const cancelMine = async (r: any) => {
    const { error } = await supabase.from('complaints').update({ status: 'cancelled' }).eq('id', r.id)
    if (error) return toast.error(errMsg(error))
    refresh()
  }
  const view = (r: any) => setLetter({ editable: false, name: r.employee?.full_name ?? '', d: { addressed_to: r.addressed_to ?? '', subject: r.subject, against_name: r.against_name, details: r.details, job_title: r.job_title ?? '', department: r.department ?? '', date: String(r.created_at).slice(0, 10) } })

  const cols: Column<any>[] = [
    { key: 'complaint_no', header: 'الرقم', render: (r) => <span className="font-mono text-xs" dir="ltr">{r.complaint_no}</span> },
    { key: 'created_at', header: 'التاريخ', render: (r) => fmtDate(r.created_at) },
    { key: 'employee', header: 'مقدّم الشكوى', render: (r) => <b>{r.employee?.full_name}</b> },
    { key: 'against_name', header: 'ضد' },
    { key: 'addressed_to', header: 'المرسل إليه', render: (r) => (r.addressed_to ? `مدير قسم ${r.addressed_to}` : 'المدراء') },
    { key: 'status', header: 'الحالة', render: (r) => <StatusBadge map={COMPLAINT_STATUS} value={r.status} /> },
    { key: 'decision_note', header: 'ملاحظة الإدارة', render: (r) => r.decision_note ?? '—' },
    { key: '_a', header: '', render: (r) => (
      <div className="flex flex-wrap gap-1">
        <Button size="sm" variant="ghost" title="عرض النموذج وطباعته" onClick={() => view(r)}><Eye className="h-4 w-4" /></Button>
        {manager && ['pending', 'reviewing'].includes(r.status) && <>
          {r.status === 'pending' && <Button size="sm" variant="secondary" title="قيد النظر" onClick={() => setDecide({ row: r, status: 'reviewing', note: '' })}><Hourglass className="h-4 w-4" /></Button>}
          <Button size="sm" variant="success" title="تم الحل" onClick={() => setDecide({ row: r, status: 'resolved', note: '' })}><CheckCircle2 className="h-4 w-4" /></Button>
          <Button size="sm" variant="secondary" title="رفض" onClick={() => setDecide({ row: r, status: 'rejected', note: '' })}><XCircle className="h-4 w-4" /></Button>
        </>}
        {r.status === 'pending' && r.created_by && !manager && <Button size="sm" variant="ghost" onClick={() => cancelMine(r)}>سحب</Button>}
      </div>) },
  ]

  return (
    <>
      <PageHeader title="الشكاوى" subtitle={manager ? 'الشكاوى المرفوعة من الموظفين — اطّلع وقرّر وطبع النموذج الرسمي' : 'قدّم شكوى عبر النموذج الرسمي وتابع حالتها'}
        actions={<>
          <Select value={status} onChange={(e) => setStatus(e.target.value)} className="w-44">
            <option value="open">المفتوحة</option><option value="resolved">تم حلها</option><option value="rejected">المرفوضة</option><option value="all">الكل</option></Select>
          {employeeId && <Button onClick={() => setLetter({ editable: true, name: me.name, d: blank() })}><FileText className="h-4 w-4" /> تقديم شكوى</Button>}
        </>} />
      {!employeeId && <p className="mb-3 rounded-xl bg-amber-50 p-3 text-sm text-amber-800">حسابك غير مرتبط بموظف، فلا يمكنك تقديم شكوى. اطلب من المدير ربطه من شاشة المستخدمين.</p>}
      <DataTable columns={cols} rows={data} loading={isLoading} empty="لا توجد شكاوى" />

      {letter && (
        <LetterModal title={letter.editable ? 'تقديم شكوى — عبّئ النموذج ثم أرسله للمدراء' : 'نموذج الشكوى'} printId="complaint-print" editable={letter.editable} onClose={() => setLetter(null)}
          actions={letter.editable ? <Button loading={busy} onClick={send}>إرسال إلى المدراء</Button> : undefined}
          render={(ed) => {
            const d = letter.d, set = (k: keyof Draft, v: string) => setLetter((l) => l && ({ ...l, d: { ...l.d, [k]: v } }))
            return (
              <div>
                <p style={{ textAlign: 'center', fontWeight: 700 }}>بسم الله الرحمن الرحيم</p>
                <p style={{ fontWeight: 700 }}>إلى / مدير قسم <LF editable={ed} w={16} value={d.addressed_to} onChange={(v) => set('addressed_to', v)} /> المحترم</p>
                <p style={{ fontWeight: 700 }}>الموضوع / <LF editable={ed} w={12} value={d.subject} onChange={(v) => set('subject', v)} /></p>
                <p>تحية طيبة ...</p>
                <p>أتقدم بهذه الشكوى بحق الموظف (<LF editable={ed} w={22} value={d.against_name} onChange={(v) => set('against_name', v)} />)،</p>
                <div style={{ margin: '.3em 0' }}><LArea editable={ed} rows={4} value={d.details} onChange={(v) => set('details', v)} /></div>
                <p>لذا، أطلب التحقق من الموضوع واتخاذ الإجراء المناسب وفقاً للتعليمات النافذة.</p>
                <p>مع خالص التقدير.</p>
                <p style={{ marginTop: '1.2em', fontWeight: 700 }}>مقدم الشكوى: <LF editable={false} value={letter.name} /></p>
                <p>الصفة الوظيفية / الإدارة: <LF editable={ed} w={14} value={d.job_title} onChange={(v) => set('job_title', v)} /> / <LF editable={ed} w={14} value={d.department} onChange={(v) => set('department', v)} /></p>
                <p>التاريخ: <LF editable={false} type="date" value={d.date} /></p>
                <LetterNote />
              </div>
            )
          }} />
      )}

      <Modal open={!!decide} onClose={() => setDecide(null)} title={decide ? `${decide.status === 'reviewing' ? 'قيد النظر' : decide.status === 'resolved' ? 'تم الحل' : 'رفض الشكوى'} — ${decide.row.complaint_no}` : ''}
        footer={<><Button variant="secondary" onClick={() => setDecide(null)}>إلغاء</Button><Button loading={busy} onClick={submitDecision}>تأكيد</Button></>}>
        <Field label="ملاحظة الإدارة (تظهر لمقدّم الشكوى)"><Textarea value={decide?.note ?? ''} onChange={(e) => setDecide((d) => d && { ...d, note: e.target.value })} /></Field>
      </Modal>
    </>
  )
}
