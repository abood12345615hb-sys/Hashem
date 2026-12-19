// يجعل نسخة Android أصغر ما يمكن: R8 + shrinkResources + لغات ar/en فقط + APK منفصل لكل معالج (arm64 / armv7) + توقيع من متغيرات البيئة
// الاستخدام (بعد npx cap add android):  node scripts/slim-android.mjs
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const web = process.env.HASHIM_WEB_DIR || path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'apps/web')
const gradle = path.join(web, 'android/app/build.gradle')
if (!fs.existsSync(gradle)) { console.log('• لا يوجد android/app/build.gradle'); process.exit(0) }
let g = fs.readFileSync(gradle, 'utf8')

if (!g.includes('HASHIM_SLIM')) {
  g = g.replace(/defaultConfig\s*\{/, (m) => `${m}\n        resConfigs "ar", "en" // HASHIM_SLIM`)
  const extra = `
    signingConfigs {
        release {
            storeFile file(System.getenv('HASHIM_KS') ?: 'release.keystore')
            storePassword System.getenv('HASHIM_KS_PASS')
            keyAlias System.getenv('HASHIM_KS_ALIAS')
            keyPassword System.getenv('HASHIM_KS_PASS')
        }
    }
    splits {
        abi {
            enable true
            reset()
            include 'arm64-v8a', 'armeabi-v7a'
            universalApk false
        }
    }
    packagingOptions {
        resources { excludes += ['META-INF/*.version', 'META-INF/LICENSE*', 'META-INF/NOTICE*', 'kotlin/**', 'DebugProbesKt.bin'] }
    }
    lint { checkReleaseBuilds false; abortOnError false }
`
  g = g.replace(/buildTypes\s*\{/, `${extra}    buildTypes {`)
  g = g.replace(/minifyEnabled\s+false/, 'minifyEnabled true\n            shrinkResources true\n            debuggable false\n            jniDebuggable false\n            crunchPngs true\n            signingConfig signingConfigs.release')
  g = g.replace('proguard-android.txt', 'proguard-android-optimize.txt')
  fs.writeFileSync(gradle, g)
  console.log('✓ Android: R8 + shrinkResources + ABI splits + resConfigs')
}

// رقم الإصدار: versionCode يزيد مع كل بناء (رقم تشغيل GitHub Actions) ليُثبَّت التحديث فوق النسخة السابقة،
// و versionName من package.json — بدونهما يبقى كل APK بالإصدار 1 / 1.0
{
  let g2 = fs.readFileSync(gradle, 'utf8')
  const pkg = JSON.parse(fs.readFileSync(path.join(web, 'package.json'), 'utf8'))
  const code = parseInt(process.env.HASHIM_VERSION_CODE || '', 10)
  const name = process.env.HASHIM_VERSION_NAME || pkg.version
  if (Number.isFinite(code) && code > 0) g2 = g2.replace(/versionCode\s+\d+/, `versionCode ${code}`)
  if (name) g2 = g2.replace(/versionName\s+"[^"]*"/, `versionName "${name}"`)
  fs.writeFileSync(gradle, g2)
  console.log(`✓ Android: الإصدار ${name}${Number.isFinite(code) && code > 0 ? ` (${code})` : ''}`)
}

const pro = path.join(web, 'android/app/proguard-rules.pro')
const rules = `
# --- Capacitor / الإضافات (لا يُحذف شيء تستدعيه الواجهة) ---
-keep class com.getcapacitor.** { *; }
-keep class io.capawesome.** { *; }
-keep @com.getcapacitor.annotation.CapacitorPlugin public class * { @com.getcapacitor.annotation.PermissionCallback <methods>; @com.getcapacitor.annotation.ActivityCallback <methods>; @com.getcapacitor.PluginMethod public <methods>; }
-keepclassmembers class * { @android.webkit.JavascriptInterface <methods>; }
-keepattributes *Annotation*, InnerClasses, Signature, Exceptions, SourceFile, LineNumberTable
-dontwarn com.getcapacitor.**
-dontwarn com.google.mlkit.**
`
if (fs.existsSync(pro) && !fs.readFileSync(pro, 'utf8').includes('io.capawesome')) { fs.appendFileSync(pro, rules); console.log('✓ Android: قواعد proguard') }
