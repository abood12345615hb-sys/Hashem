import { supabase } from '@/lib/supabase'

/** يرفع ملفاً إلى مخزن المرفقات ويعيد مساره */
export async function uploadAttachment(folder: string, file: File) {
  const path = `${folder}/${crypto.randomUUID()}-${file.name}`
  const { error } = await supabase.storage.from('attachments').upload(path, file)
  return { path, error }
}

export async function openAttachment(path: string) {
  const { data } = await supabase.storage.from('attachments').createSignedUrl(path, 120)
  if (data?.signedUrl) window.open(data.signedUrl, '_blank')
}
