import { useState } from 'react'
import { Link } from 'react-router-dom'
import { ChevronDown, ShieldCheck, UserX } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { t } from '@/lib/i18n'
import { toast } from '@/store/toast.store'
import { Modal } from '@/components/ui/Modal'
import { Button } from '@/components/ui/Button'
import { Field, Textarea } from '@/components/ui/Field'
import { CompanyMark } from './CompanyMark'

/** قائمة الحساب في الشريط العلوي: سياسة الخصوصية + طلب حذف الحساب (متطلب Apple 5.1.1) */
export function AccountMenu({ name, role, initial }: { name?: string; role?: string; initial: string }) {
  const [open, setOpen] = useState(false)
  const [del, setDel] = useState(false)
  const [reason, setReason] = useState('')
  const [busy, setBusy] = useState(false)

  const request = async () => {
    setBusy(true)
    try {
      const { error } = await supabase.rpc('fn_request_account_deletion', { p_reason: reason.trim() || null })
      if (error) throw error
      toast.success(t('أُرسل طلب حذف الحساب إلى مدير النظام'))
      setDel(false); setReason('')
    } catch (e) {
      toast.error(errMsg(e))
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="relative">
      <button type="button" onClick={() => setOpen(!open)} aria-haspopup="menu" aria-expanded={open}
        className="flex items-center gap-2.5 rounded-full border border-cream-300 bg-surface py-1 pe-2 ps-1 shadow-sm hover:bg-cream-100">
        <CompanyMark className="h-8 w-8 rounded-full text-sm" fallback={initial} />
        <div className="hidden text-start leading-tight sm:block">
          <div className="text-[13px] font-semibold text-brand-900">{name}</div>
          <div className="text-[10.5px] text-gold-700">{role}</div>
        </div>
        <ChevronDown className="h-4 w-4 text-brand-400" />
      </button>
      {open && <div className="fixed inset-0 z-40" onClick={() => setOpen(false)} />}
      {open && (
        <div role="menu" className="card absolute end-0 z-50 mt-2 w-64 overflow-hidden py-1">
          <Link to="/privacy" role="menuitem" onClick={() => setOpen(false)} className="flex items-center gap-2 px-4 py-2.5 text-sm text-brand-700 hover:bg-cream-100">
            <ShieldCheck className="h-4 w-4" /> {t('سياسة الخصوصية')}
          </Link>
          <button type="button" role="menuitem" onClick={() => { setOpen(false); setDel(true) }} className="flex w-full items-center gap-2 px-4 py-2.5 text-sm text-red-700 hover:bg-red-50">
            <UserX className="h-4 w-4" /> {t('طلب حذف حسابي')}
          </button>
        </div>
      )}
      <Modal open={del} onClose={() => setDel(false)} title={t('طلب حذف الحساب')}>
        <div className="space-y-4">
          <p className="text-sm text-brand-600">
            {t('يُرسل طلبك إلى مدير النظام ليحذف حسابك وبياناتك الشخصية. السجلات المالية والفواتير التي يلزم القانون الاحتفاظ بها تبقى باسم الشركة.')}
          </p>
          <Field label={t('السبب (اختياري)')}>
            <Textarea value={reason} maxLength={500} rows={3} onChange={(e) => setReason(e.target.value)} />
          </Field>
          <div className="flex justify-end gap-2">
            <Button variant="secondary" onClick={() => setDel(false)}>{t('إلغاء')}</Button>
            <Button variant="danger" onClick={request} loading={busy}>{t('إرسال الطلب')}</Button>
          </div>
        </div>
      </Modal>
    </div>
  )
}
