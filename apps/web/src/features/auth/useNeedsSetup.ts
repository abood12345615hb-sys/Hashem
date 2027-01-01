import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'

/** true = لا يوجد أي مستخدم بعد (يحتاج إعداداً أولياً). عند تعذر الاتصال تُعاد المحاولة تلقائياً كل 5 ثوانٍ. */
export const useNeedsSetup = () =>
  useQuery({
    queryKey: ['needs-setup'],
    retry: 2, networkMode: 'always',
    refetchInterval: (q) => (q.state.status === 'error' ? 5000 : false),
    queryFn: async () => {
      const { data, error } = await supabase.rpc('fn_needs_setup')
      if (error) throw error
      return data as boolean
    },
  })
