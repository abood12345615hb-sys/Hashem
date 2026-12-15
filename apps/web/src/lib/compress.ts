/**
 * ضغط الملفات والصور في المتصفح قبل رفعها إلى Supabase Storage لتقليل حجم التخزين والنقل.
 *  - الصور: تصغير الأبعاد + تحويل إلى WebP (أو JPEG إن لم يدعمه المتصفح) مع خفض الجودة تدريجياً حتى الوصول للحجم المستهدف.
 *  - المستندات (PDF/نصوص/CSV...): ضغط gzip وتُحفظ بامتداد «.gz» وتُفك تلقائياً عند الفتح.
 *  - ملفات مضغوطة أصلاً (docx/xlsx/zip/فيديو...) تُرفع كما هي.
 */

export type PreparedUpload = {
  blob: Blob
  /** امتداد الملف المخزّن (webp أو pdf.gz ...) */
  ext: string
  contentType: string
  originalName: string
  originalSize: number
}

type ImgOpts = { maxDim?: number; targetKB?: number }

const ALREADY_PACKED = /\.(zip|docx|xlsx|pptx|odt|ods|rar|7z|gz|mp4|mov|webm|mp3|m4a|jpe?g|webp|avif)$/i
const MIME_BY_EXT: Record<string, string> = { pdf: 'application/pdf', txt: 'text/plain', csv: 'text/csv', json: 'application/json', xml: 'application/xml', doc: 'application/msword', xls: 'application/vnd.ms-excel' }

const baseName = (n: string) => n.replace(/\.[^.]+$/, '')
const extOf = (n: string) => (n.includes('.') ? n.split('.').pop()!.toLowerCase().replace(/[^a-z0-9]/g, '') : '') || 'bin'

function toBlob(canvas: HTMLCanvasElement | OffscreenCanvas, type: string, q: number): Promise<Blob | null> {
  if ('convertToBlob' in canvas) return (canvas as OffscreenCanvas).convertToBlob({ type, quality: q }).catch(() => null)
  return new Promise((res) => (canvas as HTMLCanvasElement).toBlob(res, type, q))
}

function makeCanvas(w: number, h: number): HTMLCanvasElement | OffscreenCanvas {
  if (typeof OffscreenCanvas !== 'undefined') return new OffscreenCanvas(w, h)
  const c = document.createElement('canvas'); c.width = w; c.height = h; return c
}

/** يضغط صورة إلى أصغر حجم معقول. يعيد الأصلية إن لم ينجح الضغط أو كانت أصغر. */
export async function compressImage(file: File, { maxDim = 1600, targetKB = 250 }: ImgOpts = {}): Promise<{ blob: Blob; ext: string; type: string }> {
  const keep = { blob: file as Blob, ext: extOf(file.name), type: file.type || 'application/octet-stream' }
  if (!file.type.startsWith('image/') || /svg|gif/.test(file.type)) return keep
  try {
    const bmp = await createImageBitmap(file, { imageOrientation: 'from-image' })
    let scale = Math.min(1, maxDim / Math.max(bmp.width, bmp.height))
    let best: Blob | null = null
    let type = 'image/webp'
    for (let round = 0; round < 4; round++) {
      const w = Math.max(1, Math.round(bmp.width * scale)), h = Math.max(1, Math.round(bmp.height * scale))
      const canvas = makeCanvas(w, h)
      const ctx = canvas.getContext('2d') as CanvasRenderingContext2D | null
      if (!ctx) return keep
      if (type === 'image/jpeg') { ctx.fillStyle = '#fff'; ctx.fillRect(0, 0, w, h) }
      ctx.drawImage(bmp, 0, 0, w, h)
      for (const q of [0.78, 0.66, 0.55, 0.45]) {
        const b = await toBlob(canvas, type, q)
        if (!b) return keep
        if (b.type !== type && type === 'image/webp') { type = 'image/jpeg'; round = -1; break } // المتصفح لا يدعم WebP
        best = b
        if (b.size <= targetKB * 1024) break
      }
      if (round === -1) { scale = Math.min(1, maxDim / Math.max(bmp.width, bmp.height)); continue }
      if (best && best.size <= targetKB * 1024) break
      scale *= 0.8 // ما زالت كبيرة: صغّر الأبعاد وأعد المحاولة
    }
    bmp.close?.()
    if (!best || best.size >= file.size) return keep
    return { blob: best, ext: type === 'image/webp' ? 'webp' : 'jpg', type }
  } catch {
    return keep
  }
}

async function gzip(file: Blob): Promise<Blob | null> {
  if (typeof CompressionStream === 'undefined') return null
  try { return await new Response(file.stream().pipeThrough(new CompressionStream('gzip'))).blob() } catch { return null }
}

/** يجهّز أي ملف للرفع بأعلى ضغط ممكن */
export async function prepareUpload(file: File, opts?: ImgOpts): Promise<PreparedUpload> {
  const base = { originalName: file.name, originalSize: file.size }
  if (file.type.startsWith('image/')) {
    const r = await compressImage(file, opts)
    return { ...base, blob: r.blob, ext: r.ext, contentType: r.type }
  }
  if (!ALREADY_PACKED.test(file.name) && !/^(video|audio)\//.test(file.type)) {
    const z = await gzip(file)
    if (z && z.size < file.size * 0.92) return { ...base, blob: z, ext: `${extOf(file.name)}.gz`, contentType: 'application/gzip' }
  }
  return { ...base, blob: file, ext: extOf(file.name), contentType: file.type || 'application/octet-stream' }
}

/** يفتح ملفاً مخزّناً (يفك ضغط gzip عند الحاجة) في تبويب جديد */
export async function openStoredUrl(signedUrl: string, path: string) {
  if (!/\.gz$/i.test(path)) { window.open(signedUrl, '_blank'); return }
  const res = await fetch(signedUrl)
  if (!res.ok || !res.body) throw new Error('تعذّر تنزيل الملف')
  const inner = path.replace(/\.gz$/i, '')
  const type = MIME_BY_EXT[extOf(inner)] ?? 'application/octet-stream'
  const out = await new Response(res.body.pipeThrough(new DecompressionStream('gzip'))).blob()
  window.open(URL.createObjectURL(new Blob([out], { type })), '_blank')
}

export { baseName }
