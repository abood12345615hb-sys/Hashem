# الإشعارات والتطبيق مغلق — Android و iOS والموقع

## كيف يعمل
1. أي إشعار جديد في النظام (طلب بضاعة، اعتماد، تحويل، تنبيه أمني…) يُكتب في جدول `notifications` كالمعتاد.
2. محفّز `push_dispatch` يستدعي دالة **send-push** (Supabase Edge Function).
3. الدالة تحسب المستلمين بنفس منطق جرس الإشعارات (المستخدم / الدور / الفرع / البوث) وترسل لكل أجهزتهم عبر **Firebase Cloud Messaging**.
4. الضغط على الإشعار يفتح الصفحة المرتبطة (الطلب، التحويل، الاعتمادات…).

| المنصة | يحتاج | ملاحظات |
|---|---|---|
| Android | `google-services.json` | يطلب الإذن تلقائياً بعد أول دخول (Android 13+) |
| iOS (تطبيق App Store) | `GoogleService-Info.plist` + مفتاح APNs في Firebase | يطلب الإذن تلقائياً بعد أول دخول |
| الموقع (Chrome / Edge / Firefox / Safari) | قيم Firebase للويب + مفتاح VAPID | زر «تفعيل الإشعارات على هذا الجهاز» في قائمة الجرس وصفحة الإشعارات |
| iPhone من المتصفح | نفس قيم الويب | يعمل فقط بعد «إضافة إلى الشاشة الرئيسية» (iOS 16.4+) |
| تطبيق ويندوز | — | غير مدعوم؛ الإشعارات داخل التطبيق كما هي |

بدون الإعداد يعمل كل شيء كما كان، والإشعارات الخارجية معطّلة بهدوء.

## خطوات الإعداد (مرة واحدة)

### 1) مشروع Firebase
[console.firebase.google.com](https://console.firebase.google.com) ← Add project (يمكن تعطيل Google Analytics).

### 2) تطبيق Android
Project settings ← Your apps ← Android:
- Package name: `com.hashim.erp`
- SHA-256 (اختياري): `09:24:C7:C5:7F:B1:E9:B2:A2:D1:86:05:A5:41:8A:C0:02:D0:E3:5B:E6:C1:53:5C:BC:94:72:61:72:72:6F:C1`
- نزّل **google-services.json** ← يوضع في `apps/web/branding/firebase/`

### 3) تطبيق iOS
- Apple Developer ← Keys ← أنشئ مفتاح **APNs** (.p8) ← ارفعه في Firebase: Project settings ← Cloud Messaging ← Apple app configuration.
- Firebase ← Add app ← Apple، Bundle ID: `com.hashim.erp` ← نزّل **GoogleService-Info.plist** ← `apps/web/branding/firebase/`

### 4) الموقع
- Firebase ← Add app ← Web ← انسخ قيم `firebaseConfig` إلى `apps/web/.env.production`:
  ```
  VITE_FIREBASE_API_KEY=...
  VITE_FIREBASE_AUTH_DOMAIN=...
  VITE_FIREBASE_PROJECT_ID=...
  VITE_FIREBASE_MESSAGING_SENDER_ID=...
  VITE_FIREBASE_APP_ID=...
  ```
- Project settings ← Cloud Messaging ← Web Push certificates ← **Generate key pair** ← انسخ المفتاح العام:
  ```
  VITE_FIREBASE_VAPID_KEY=...
  ```
- أضف نفس المتغيرات في Vercel (Production + Preview).

> كل ما سبق قيم **عامة** غير سرية.

### 5) حساب الخدمة (سرّي — لا يُرسل لأحد ولا يُرفع للمستودع)
Firebase ← Project settings ← Service accounts ← **Generate new private key** ← ملف JSON.
افتح Supabase ← Edge Functions ← Secrets ← أضف:
- الاسم: `FIREBASE_SERVICE_ACCOUNT`
- القيمة: محتوى ملف JSON كاملاً

## الحماية
- `push_tokens`: كل مستخدم يرى أجهزته فقط؛ التسجيل والحذف عبر دوال مقيدة بالمستخدم نفسه (حد 15 جهازاً).
- دالة send-push لا تقبل إلا إشعاراً حقيقياً أُنشئ خلال آخر 10 دقائق ولم يُرسل بعد (لا تكرار ولا إرسال من الخارج)، والمستلمون يُحسبون في قاعدة البيانات.
- تسجيل الخروج يحذف رمز الجهاز فلا تصل إشعارات حساب آخر على جهاز مشترك.
- الرموز المنتهية (تطبيق محذوف) تُحذف تلقائياً.
