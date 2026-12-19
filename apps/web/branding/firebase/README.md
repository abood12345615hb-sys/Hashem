# ملفات إعداد Firebase (غير سرية)

ضع هنا ملفات Firebase لتفعيل الإشعارات في التطبيقات:

| الملف | المنصة | من أين |
|---|---|---|
| `google-services.json` | Android | Firebase ← إعدادات المشروع ← تطبيق Android (الحزمة `com.hashim.erp`) |
| `GoogleService-Info.plist` | iOS | Firebase ← إعدادات المشروع ← تطبيق Apple (Bundle ID `com.hashim.erp`) |

هذه الملفات تحتوي معرّفات عامة فقط ويمكن رفعها للمستودع.
**لا تضع هنا** ملف حساب الخدمة (service account) — مكانه أسرار Supabase باسم `FIREBASE_SERVICE_ACCOUNT`.

بدون الملف المناسب يُبنى التطبيق كما هو والإشعارات مُعطّلة على تلك المنصة.
