import { useEffect, useRef } from 'react'
import JsBarcode from 'jsbarcode'
import { fmtMoney } from '@/lib/formatters'

const ean13Ok = (c: string) => /^\d{13}$/.test(c)
  && (10 - ([...c.slice(0, 12)].reduce((s, d, i) => s + Number(d) * (i % 2 ? 3 : 1), 0) % 10)) % 10 === Number(c[12])

/** ملصق واحد: الباركود يتمدد بعرض الملصق مع هامش أبيض على جانبيه (لازم لقراءة الماسح)، فلا يلامس الملصق المجاور */
function Label({ product }: { product: any }) {
  const ref = useRef<SVGSVGElement>(null)
  const code = String(product.barcode ?? '')
  useEffect(() => {
    const svg = ref.current
    if (!svg || !code) return
    try {
      JsBarcode(svg, code, { format: ean13Ok(code) ? 'EAN13' : 'CODE128', flat: true, width: 2, height: 40, margin: 0, displayValue: false })
      const w = parseFloat(svg.getAttribute('width') ?? ''), h = parseFloat(svg.getAttribute('height') ?? '')
      if (w && h) { svg.setAttribute('viewBox', `0 0 ${w} ${h}`); svg.setAttribute('preserveAspectRatio', 'none'); svg.removeAttribute('width'); svg.removeAttribute('height') }
    } catch { /* باركود غير صالح */ }
  }, [code])
  return (
    <div className="barcode-label rounded border border-dashed border-stone-400 bg-white py-1.5 text-center text-[10px] leading-4 text-black">
      <div className="truncate px-1 font-semibold">{product.name}</div>
      <div className="px-[3mm]"><svg ref={ref} className="my-0.5 block h-[9mm] w-full" shapeRendering="crispEdges" /></div>
      <div dir="ltr" className="font-mono text-[11px] tracking-wider">{code}</div>
      {Number(product.retail_price) > 0 && <div>{fmtMoney(product.retail_price)}</div>}
    </div>
  )
}

/** ملصقات للطباعة بفاصل واضح بين الأعمدة والصفوف */
export function BarcodeLabels({ products, copies }: { products: any[]; copies: number }) {
  return (
    <div id="print-area" className="barcode-labels">
      {products.flatMap((p) => Array.from({ length: copies }, (_, i) => <Label key={`${p.id}-${i}`} product={p} />))}
    </div>
  )
}
