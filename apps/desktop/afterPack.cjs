// يُشغَّل بعد تجهيز ملفات البرنامج وقبل بناء المثبّت: يحذف ما لا يحتاجه نظام هاشم من Electron لتصغير الحجم.
//  - dxcompiler.dll (~25MB): مترجم ظلال DirectX لواجهة WebGPU — النظام لا يستخدم WebGPU.
// لا نحذف d3dcompiler_47 / vk_swiftshader / vulkan-1: يعتمد عليها العرض على الأجهزة الضعيفة والأجهزة الافتراضية.
const fs = require('node:fs')
const path = require('node:path')

exports.default = async function afterPack(context) {
  if (context.electronPlatformName !== 'win32') return
  let saved = 0
  for (const f of ['dxcompiler.dll', 'dxil.dll']) {
    const p = path.join(context.appOutDir, f)
    if (fs.existsSync(p)) { saved += fs.statSync(p).size; fs.unlinkSync(p) }
  }
  console.log(`  • تقليص Electron: حُذف ${(saved / 1048576).toFixed(1)} MB غير مستخدمة`)
}
