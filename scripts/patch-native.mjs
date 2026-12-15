// يضيف أذونات الكاميرا (مسح الباركود) والتخزين (النسخ الاحتياطي) لمشروعي Android و iOS بعد `npx cap add`
// الاستخدام: node scripts/patch-native.mjs   (بعد npx cap add android / ios)
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const web = process.env.HASHIM_WEB_DIR || path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'apps/web')
const manifest = path.join(web, 'android/app/src/main/AndroidManifest.xml')
if (fs.existsSync(manifest)) {
  let m = fs.readFileSync(manifest, 'utf8')
  const perms = [
    '<uses-permission android:name="android.permission.CAMERA" />',
    '<uses-feature android:name="android.hardware.camera" android:required="false" />',
    '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />',
    '<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29" />',
  ]
  for (const p of perms) if (!m.includes(p.split(' ')[1])) m = m.replace('<application', `${p}\n    <application`)
  // تنزيل نموذج ML Kit للباركود مع التطبيق من Google Play
  const meta = '<meta-data android:name="com.google.mlkit.vision.DEPENDENCIES" android:value="barcode_ui"/>'
  if (!m.includes('com.google.mlkit.vision.DEPENDENCIES')) m = m.replace('</application>', `    ${meta}\n    </application>`)
  if (!m.includes('requestLegacyExternalStorage')) m = m.replace('<application', '<application android:requestLegacyExternalStorage="true"')
  fs.writeFileSync(manifest, m)
  console.log('✓ Android: أذونات الكاميرا والتخزين')
} else console.log('• لا يوجد مشروع Android (شغّل npx cap add android أولاً)')

// منع تصوير الشاشة وتسجيلها في تطبيق Android (FLAG_SECURE) — يُخفي المحتوى أيضاً في قائمة التطبيقات الأخيرة
function findFile(dir, names) {
  if (!fs.existsSync(dir)) return null
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name)
    if (e.isDirectory()) { const r = findFile(p, names); if (r) return r } else if (names.includes(e.name)) return p
  }
  return null
}
const activity = findFile(path.join(web, 'android/app/src/main/java'), ['MainActivity.java', 'MainActivity.kt'])
if (activity) {
  let a = fs.readFileSync(activity, 'utf8')
  if (!a.includes('FLAG_SECURE')) {
    const pkg = a.match(/^package\s+([\w.]+);?/m)?.[1] ?? 'com.hashim.erp'
    a = activity.endsWith('.kt')
      ? `package ${pkg}

import android.os.Bundle
import android.view.WindowManager
import com.getcapacitor.BridgeActivity

class MainActivity : BridgeActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // منع تصوير الشاشة وتسجيلها
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
    }
}
`
      : `package ${pkg};

import android.os.Bundle;
import android.view.WindowManager;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        // منع تصوير الشاشة وتسجيلها
        getWindow().setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE);
    }
}
`
    if (!/class MainActivity\s*(extends BridgeActivity\s*\{\s*\}|:\s*BridgeActivity\(\))\s*$/m.test(fs.readFileSync(activity, 'utf8').trim()) && !/extends BridgeActivity\s*\{\s*\}/.test(fs.readFileSync(activity, 'utf8'))) {
      console.log('! MainActivity معدّل مسبقاً — أضف FLAG_SECURE يدوياً:', activity)
    } else {
      fs.writeFileSync(activity, a)
      console.log('✓ Android: منع تصوير الشاشة (FLAG_SECURE)')
    }
  }
}

const plist = path.join(web, 'ios/App/App/Info.plist')
if (fs.existsSync(plist)) {
  let p = fs.readFileSync(plist, 'utf8')
  const add = {
    NSCameraUsageDescription: 'لمسح باركود المنتجات',
    UIFileSharingEnabled: true,
    LSSupportsOpeningDocumentsInPlace: true,
  }
  for (const [k, v] of Object.entries(add)) {
    if (p.includes(`<key>${k}</key>`)) continue
    const val = typeof v === 'boolean' ? (v ? '<true/>' : '<false/>') : `<string>${v}</string>`
    p = p.replace(/<\/dict>\s*<\/plist>\s*$/, `\t<key>${k}</key>\n\t${val}\n</dict>\n</plist>\n`)
  }
  fs.writeFileSync(plist, p)
  console.log('✓ iOS: إذن الكاميرا وإظهار مجلد النسخ في تطبيق الملفات')
} else console.log('• لا يوجد مشروع iOS')

// ───── الهوية: اسم التطبيق «هاشم للطيب» + أيقونة الشعار لتطبيقي Android و iOS ─────
const APP_NAME = 'هاشم للطيب'
const brand = path.join(web, 'branding')

// Android: الاسم + أيقونات الإطلاق (عادية ودائرية وأمامية للأيقونة التكيّفية) + خلفية بيضاء
const resDir = path.join(web, 'android/app/src/main/res')
if (fs.existsSync(resDir)) {
  const strings = path.join(resDir, 'values/strings.xml')
  if (fs.existsSync(strings)) {
    let x = fs.readFileSync(strings, 'utf8')
    x = x.replace(/(<string name="app_name">)[^<]*(<\/string>)/, `$1${APP_NAME}$2`)
         .replace(/(<string name="title_activity_main">)[^<]*(<\/string>)/, `$1${APP_NAME}$2`)
    fs.writeFileSync(strings, x)
  }
  const bg = path.join(resDir, 'values/ic_launcher_background.xml')
  fs.mkdirSync(path.dirname(bg), { recursive: true })
  fs.writeFileSync(bg, '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#FCFBFA</color>\n</resources>\n')
  const src = path.join(brand, 'android')
  if (fs.existsSync(src)) {
    for (const d of fs.readdirSync(src)) {
      const to = path.join(resDir, d)
      fs.mkdirSync(to, { recursive: true })
      for (const f of fs.readdirSync(path.join(src, d))) fs.copyFileSync(path.join(src, d, f), path.join(to, f))
    }
    console.log('✓ Android: اسم «هاشم للطيب» وأيقونة الشعار')
  }
}

// iOS: أيقونة 1024 + اسم العرض
const iconSet = path.join(web, 'ios/App/App/Assets.xcassets/AppIcon.appiconset')
if (fs.existsSync(iconSet) && fs.existsSync(path.join(brand, 'ios-icon-1024.png'))) {
  fs.copyFileSync(path.join(brand, 'ios-icon-1024.png'), path.join(iconSet, 'AppIcon-512@2x.png'))
  console.log('✓ iOS: أيقونة الشعار')
}
if (fs.existsSync(plist)) {
  let p = fs.readFileSync(plist, 'utf8')
  p = /<key>CFBundleDisplayName<\/key>/.test(p)
    ? p.replace(/(<key>CFBundleDisplayName<\/key>\s*<string>)[^<]*(<\/string>)/, `$1${APP_NAME}$2`)
    : p.replace(/<\/dict>\s*<\/plist>\s*$/, `\t<key>CFBundleDisplayName</key>\n\t<string>${APP_NAME}</string>\n</dict>\n</plist>\n`)
  fs.writeFileSync(plist, p)
  console.log('✓ iOS: اسم التطبيق «هاشم للطيب»')
}
