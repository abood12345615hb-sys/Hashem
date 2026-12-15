import { supabase } from '@/lib/supabase'
import { baseName, openStoredUrl, prepareUpload } from '@/lib/compress'

/** يضغط الملف بأعلى درجة ثم يرفعه إلى مخزن المرفقات ويعيد مساره */
export async function uploadAttachment(folder: string, file: File) {
  const p = await prepareUpload(file)
  const safe = baseName(file.name).replace(/[^\w\u0600-\u06FF-]+/g, '_').slice(0, 60) || 'file'
  const path = `${folder}/${crypto.randomUUID()}-${safe}.${p.ext}`
  const { error } = await supabase.storage.from('attachments').upload(path, p.blob, { contentType: p.contentType })
  return { path, error }
}

export async function openAttachment(path: string) {
  const { data } = await supabase.storage.from('attachments').createSignedUrl(path, 120)
  if (data?.signedUrl) await openStoredUrl(data.signedUrl, path)
}
