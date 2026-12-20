import { useEffect, useState } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { UserCheck } from 'lucide-react'
import { supabase } from '@/lib/supabase'
import { errMsg } from '@/lib/errors'
import { toast } from '@/store/toast.store'
import { useSetting } from '@/hooks/useLookups'
import { Button } from '@/components/ui/Button'

/** حسابات مستثناة من «موافقة الإدارة» على الأجهزة الجديدة — مثل حساب مراجعة Apple (يدخل من أجهزة لا نعرفها). لمدير النظام فقط. */
export function DeviceExempt({ users }: { users: { id: string; full_name: string; role_name?: string }[] }) {
  const qc = useQueryClient()
  const { data } = useSetting<{ value: string[] }>('security.device_exempt_users', { value: [] })
  const [ids, setIds] = useState<Set<string>>(new Set())
  const [busy, setBusy] = useState(false)
  useEffect(() => { setIds(new Set(data?.value ?? [])) }, [data])

  const toggle = (id: string) => setIds((s) => { const n = new Set(s); n.has(id) ? n.delete(id) : n.add(id); return n })
  const save = async () => {
    setBusy(true)
    try {
      const { error } = await supabase.rpc('fn_set_device_exempt_users', { p_ids: [...ids] })
      if (error) throw error
      toast.success('تم الحفظ')
      qc.invalidateQueries({ queryKey: ['setting', 'security.device_exempt_users'] })
    } catch (e) { toast.error(errMsg(e)) } finally { setBusy(false) }
  }

  return (
    <div className="card max-w-2xl space-y-3 p-5 text-sm">
      <h3 className="flex items-center gap-2 font-bold text-brand-800"><UserCheck className="h-5 w-5" /> حسابات مستثناة من موافقة الأجهزة</h3>
      <p className="text-xs leading-6 text-brand-500">تدخل هذه الحسابات من أي جهاز دون انتظار الاعتماد، مثل حساب المراجعة الذي تقدّمه لـ Apple. اجعل القائمة قصيرة، والجهاز المحظور يبقى محظوراً.</p>
      <div className="max-h-56 divide-y divide-cream-100 overflow-y-auto rounded-xl border border-cream-300">
        {users.map((u) => (
          <label key={u.id} className="flex cursor-pointer items-center gap-3 px-3 py-2 hover:bg-cream-100">
            <input type="checkbox" className="h-4 w-4 accent-brand-700" checked={ids.has(u.id)} onChange={() => toggle(u.id)} />
            <span>{u.full_name}{u.role_name && <span className="ms-1 text-xs text-brand-400">— {u.role_name}</span>}</span>
          </label>
        ))}
      </div>
      <div className="flex justify-end"><Button onClick={save} loading={busy}>حفظ</Button></div>
    </div>
  )
}
