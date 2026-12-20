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

// ───── الإشعارات (Firebase Cloud Messaging) ─────
// تُفعَّل لكل منصة فقط إن وُجد ملف إعدادها في apps/web/branding/firebase (انظر README هناك)
const fbDir = path.join(brand, 'firebase')

// Android: ملف google-services.json + أيقونة الإشعار البيضاء ولونها والقناة الافتراضية
const gsJson = path.join(fbDir, 'google-services.json')
if (fs.existsSync(resDir) && fs.existsSync(gsJson)) {
  const cfg = JSON.parse(fs.readFileSync(gsJson, 'utf8'))
  const pkgs = (cfg.client ?? []).map((c) => c.client_info?.android_client_info?.package_name)
  if (!pkgs.includes('com.hashim.erp')) {
    console.error('✗ google-services.json لا يحتوي الحزمة com.hashim.erp — أضف تطبيق Android بهذا الاسم في Firebase')
    process.exit(1)
  }
  fs.copyFileSync(gsJson, path.join(web, 'android/app/google-services.json'))
  const colors = path.join(resDir, 'values/notification_color.xml')
  fs.writeFileSync(colors, '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="notification_color">#7A5230</color>\n</resources>\n')
  let m = fs.readFileSync(manifest, 'utf8')
  const metas = [
    ['com.google.firebase.messaging.default_notification_icon', 'android:resource="@drawable/ic_stat_notify"'],
    ['com.google.firebase.messaging.default_notification_color', 'android:resource="@color/notification_color"'],
    ['com.google.firebase.messaging.default_notification_channel_id', 'android:value="hashim_default"'],
    ['firebase_analytics_collection_enabled', 'android:value="false"'],
  ]
  for (const [name, val] of metas) {
    if (!m.includes(name)) m = m.replace('</application>', `    <meta-data android:name="${name}" ${val} />\n    </application>`)
  }
  fs.writeFileSync(manifest, m)
  console.log('✓ Android: الإشعارات مفعّلة (Firebase)')
} else if (fs.existsSync(resDir)) console.log('• Android: لا يوجد branding/firebase/google-services.json — الإشعارات معطّلة في هذه النسخة')

// iOS: GoogleService-Info.plist + صلاحية الإشعارات + تمرير رمز APNs إلى Firebase
const gsPlist = path.join(fbDir, 'GoogleService-Info.plist')
const iosApp = path.join(web, 'ios/App/App')
if (fs.existsSync(iosApp) && fs.existsSync(gsPlist)) {
  fs.copyFileSync(gsPlist, path.join(iosApp, 'GoogleService-Info.plist'))

  // الصلاحية: aps-environment (production لنسخ TestFlight / App Store)
  fs.writeFileSync(path.join(iosApp, 'App.entitlements'), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>aps-environment</key>
\t<string>${process.env.HASHIM_APS_ENV || 'production'}</string>
</dict>
</plist>
`)

  // ملف المشروع: إضافة GoogleService-Info.plist للموارد + ربط ملف الصلاحيات
  const pbx = path.join(web, 'ios/App/App.xcodeproj/project.pbxproj')
  let x = fs.readFileSync(pbx, 'utf8')
  if (!x.includes('GoogleService-Info.plist')) {
    const FREF = 'A1B2C3D4E5F6A7B8C9D0E1F2', BFILE = 'A1B2C3D4E5F6A7B8C9D0E1F3'
    x = x.replace('/* End PBXBuildFile section */', `\t\t${BFILE} /* GoogleService-Info.plist in Resources */ = {isa = PBXBuildFile; fileRef = ${FREF} /* GoogleService-Info.plist */; };\n/* End PBXBuildFile section */`)
      .replace('/* End PBXFileReference section */', `\t\t${FREF} /* GoogleService-Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = "GoogleService-Info.plist"; sourceTree = "<group>"; };\n/* End PBXFileReference section */`)
      .replace(/(\n(\t+)[0-9A-F]{24} \/\* Info\.plist \*\/,\n)/, `$1$2${FREF} /* GoogleService-Info.plist */,\n`)
      .replace(/(isa = PBXResourcesBuildPhase;[\s\S]*?files = \(\n)/, `$1\t\t\t\t${BFILE} /* GoogleService-Info.plist in Resources */,\n`)
  }
  if (!x.includes('CODE_SIGN_ENTITLEMENTS')) x = x.replace(/(\n(\t+)INFOPLIST_FILE = App\/Info\.plist;)/g, `\n$2CODE_SIGN_ENTITLEMENTS = App/App.entitlements;$1`)
  fs.writeFileSync(pbx, x)

  // Info.plist: استقبال الإشعارات في الخلفية
  let p = fs.readFileSync(plist, 'utf8')
  if (!p.includes('<key>UIBackgroundModes</key>'))
    p = p.replace(/<\/dict>\s*<\/plist>\s*$/, '\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>remote-notification</string>\n\t</array>\n</dict>\n</plist>\n')
  fs.writeFileSync(plist, p)

  // AppDelegate: تمرير رمز APNs والإشعارات الصامتة إلى الإضافة
  const delegate = path.join(iosApp, 'AppDelegate.swift')
  let d = fs.readFileSync(delegate, 'utf8')
  if (!d.includes('capacitorDidRegisterForRemoteNotifications')) {
    d = d.replace(/\n}\s*$/, `
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        NotificationCenter.default.post(name: .capacitorDidRegisterForRemoteNotifications, object: deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        NotificationCenter.default.post(name: .capacitorDidFailToRegisterForRemoteNotifications, object: error)
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        NotificationCenter.default.post(name: Notification.Name.init("didReceiveRemoteNotification"), object: completionHandler, userInfo: userInfo)
    }
}
`)
    fs.writeFileSync(delegate, d)
  }
  console.log('✓ iOS: الإشعارات مفعّلة (Firebase + APNs)')
} else if (fs.existsSync(iosApp)) console.log('• iOS: لا يوجد branding/firebase/GoogleService-Info.plist — الإشعارات معطّلة (والإضافة تحتاجه لتعمل)')

// ───── متطلبات App Store لتطبيق iOS ─────
//  • ITSAppUsesNonExemptEncryption = NO: التطبيق يستخدم HTTPS فقط (معفى من وثائق التصدير)
//  • PrivacyInfo.xcprivacy: إعلان البيانات المجمّعة (بلا تتبع) وأسباب واجهات النظام الحساسة
if (fs.existsSync(iosApp) && fs.existsSync(plist)) {
  let p = fs.readFileSync(plist, 'utf8')
  if (!p.includes('<key>ITSAppUsesNonExemptEncryption</key>'))
    p = p.replace(/<\/dict>\s*<\/plist>\s*$/, '\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>\n</dict>\n</plist>\n')
  fs.writeFileSync(plist, p)

  const dataType = (type) => `\t\t<dict>
\t\t\t<key>NSPrivacyCollectedDataType</key>
\t\t\t<string>${type}</string>
\t\t\t<key>NSPrivacyCollectedDataTypeLinked</key>
\t\t\t<true/>
\t\t\t<key>NSPrivacyCollectedDataTypeTracking</key>
\t\t\t<false/>
\t\t\t<key>NSPrivacyCollectedDataTypePurposes</key>
\t\t\t<array>
\t\t\t\t<string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>
\t\t\t</array>
\t\t</dict>`
  const types = ['NSPrivacyCollectedDataTypeName', 'NSPrivacyCollectedDataTypePhoneNumber', 'NSPrivacyCollectedDataTypeEmailAddress',
    'NSPrivacyCollectedDataTypeUserID', 'NSPrivacyCollectedDataTypeDeviceID', 'NSPrivacyCollectedDataTypeProductInteraction',
    'NSPrivacyCollectedDataTypeOtherUserContent']
  fs.writeFileSync(path.join(iosApp, 'PrivacyInfo.xcprivacy'), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>NSPrivacyTracking</key>
\t<false/>
\t<key>NSPrivacyTrackingDomains</key>
\t<array/>
\t<key>NSPrivacyCollectedDataTypes</key>
\t<array>
${types.map(dataType).join('\n')}
\t</array>
\t<key>NSPrivacyAccessedAPITypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>NSPrivacyAccessedAPIType</key>
\t\t\t<string>NSPrivacyAccessedAPICategoryUserDefaults</string>
\t\t\t<key>NSPrivacyAccessedAPITypeReasons</key>
\t\t\t<array>
\t\t\t\t<string>CA92.1</string>
\t\t\t</array>
\t\t</dict>
\t</array>
</dict>
</plist>
`)
  const pbx = path.join(web, 'ios/App/App.xcodeproj/project.pbxproj')
  let x = fs.readFileSync(pbx, 'utf8')
  if (!x.includes('PrivacyInfo.xcprivacy')) {
    const FREF = 'B1C2D3E4F5A6B7C8D9E0F1A2', BFILE = 'B1C2D3E4F5A6B7C8D9E0F1A3'
    x = x.replace('/* End PBXBuildFile section */', `\t\t${BFILE} /* PrivacyInfo.xcprivacy in Resources */ = {isa = PBXBuildFile; fileRef = ${FREF} /* PrivacyInfo.xcprivacy */; };\n/* End PBXBuildFile section */`)
      .replace('/* End PBXFileReference section */', `\t\t${FREF} /* PrivacyInfo.xcprivacy */ = {isa = PBXFileReference; lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; sourceTree = "<group>"; };\n/* End PBXFileReference section */`)
      .replace(/(\n(\t+)[0-9A-F]{24} \/\* Info\.plist \*\/,\n)/, `$1$2${FREF} /* PrivacyInfo.xcprivacy */,\n`)
      .replace(/(isa = PBXResourcesBuildPhase;[\s\S]*?files = \(\n)/, `$1\t\t\t\t${BFILE} /* PrivacyInfo.xcprivacy in Resources */,\n`)
    fs.writeFileSync(pbx, x)
  }
  console.log('✓ iOS: ملف الخصوصية PrivacyInfo.xcprivacy وإعفاء التشفير')
}
