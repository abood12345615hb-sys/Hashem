import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { useAuth } from '@/store/auth.store'

/** بيانات الموظف الحالي لتعبئة القوالب مسبقاً (الاسم، المسمى الوظيفي، الإدارة/الفرع) */
export function useMyLetterInfo() {
  const profile = useAuth((s) => s.profile)
  const { data } = useQuery({
    queryKey: ['my-letter-info', profile?.employee_id], enabled: !!profile?.employee_id, staleTime: 5 * 60_000,
    queryFn: async () => (await supabase.from('employees').select('full_name,job_title').eq('id', profile!.employee_id!).maybeSingle()).data,
  })
  return {
    name: data?.full_name ?? profile?.full_name ?? '',
    jobTitle: data?.job_title ?? '',
    department: profile?.branch?.name ?? '',
  }
}
