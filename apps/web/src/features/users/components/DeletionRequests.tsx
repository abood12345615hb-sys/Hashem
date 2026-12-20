import { useQuery, useQueryClient } from '@tanstack/react-query'
import { UserX } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { fmtDateTime } from '@/lib/formatters'
import { Button } from '@/components/ui/Button'

type Req = { id: string; reason: string | null; created_at: string; user: { full_name: string; username: string | null } | null }

/** طلبات حذف الحساب المعلّقة (لمدير النظام): احذف أو أوقف الحساب من الجدول ثم علّم الطلب */
export function DeletionRequests() {
  const qc = useQueryClient()
  const { data } = useQuery({
    queryKey: ['deletion-requests'],
    queryFn: async () => {
      const { data, error } = await supabase.from('account_deletion_requests')
        .select('id,reason,created_at,user:profiles!user_id(full_name,username)').eq('status', 'pending').order('created_at')
      if (error) throw error
      return (data ?? []) as unknown as Req[]
    },
  })
  if (!data?.length) return null

  const handle = async (id: string, status: 'done' | 'rejected') => {
    try {
      const { error } = await supabase.rpc('fn_handle_account_deletion', { p_id: id, p_status: status })
      if (error) throw error
      toast.success(status === 'done' ? 'عُلّم الطلب كمنفّذ' : 'رُفض الطلب')
      qc.invalidateQueries({ queryKey: ['deletion-requests'] })
    } catch (e) { toast.error(errMsg(e)) }
  }

  return (
    <div className="card mb-4 border border-red-200 p-4">
      <h3 className="mb-1 flex items-center gap-2 font-bold text-red-800"><UserX className="h-5 w-5" /> طلبات حذف الحساب ({data.length})</h3>
      <p className="mb-3 text-xs text-brand-500">احذف حساب المستخدم أو أوقفه من الجدول أدناه، ثم علّم الطلب كمنفّذ.</p>
      <div className="divide-y divide-cream-200">
        {data.map((r) => (
          <div key={r.id} className="flex flex-wrap items-center justify-between gap-2 py-2">
            <div className="min-w-0">
              <b className="text-sm">{r.user?.full_name ?? '—'}</b>
              {r.user?.username && <span className="ms-2 text-xs text-brand-400" dir="ltr">{r.user.username}</span>}
              <div className="text-xs text-brand-500">{fmtDateTime(r.created_at)}{r.reason ? ` · ${r.reason}` : ''}</div>
            </div>
            <div className="flex gap-2">
              <Button size="sm" variant="secondary" onClick={() => handle(r.id, 'rejected')}>رفض</Button>
              <Button size="sm" variant="danger" onClick={() => handle(r.id, 'done')}>تم الحذف</Button>
            </div>
          </div>
        ))}
      </div>
    </div>
  )
}
