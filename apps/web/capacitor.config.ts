import type { CapacitorConfig } from '@capacitor/cli'

const config: CapacitorConfig = {
  appId: 'com.hashim.erp',
  appName: 'هاشم للطيب',
  webDir: 'dist',
  server: { androidScheme: 'https' },
  // نسخة الإصدار (Release): لا تصحيح للـ WebView من الكمبيوتر، ولا محتوى http مختلط، ولا سجلات في الإنتاج
  loggingBehavior: 'none',
  plugins: {
    // iOS والتطبيق مفتوح: التنبيه يظهر داخل الواجهة (التحديث اللحظي)، فلا نكرر الشريط العلوي
    FirebaseMessaging: { presentationOptions: ['badge', 'sound'] },
  },
  android: {
    webContentsDebuggingEnabled: false,
    allowMixedContent: false,
    captureInput: false,
  },
}

export default config
