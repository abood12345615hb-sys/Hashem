# إصلاحات الفحص الأمني — Patch 36 (2026-12-19)

طُبّقت هذه الإصلاحات على قاعدة Supabase الحية (`lezzbokwhctkfmlanibf`) ودالة `manage-user`، وهي موجودة في هذا المجلد أيضاً.

## ما تغيّر

| الثغرة | الإصلاح | أين |
| --- | --- | --- |
| H1 تصعيد الصلاحيات إلى مدير النظام | محفّزات على `profiles` و`roles` و`role_permissions` تمنع غير مدير النظام من منح دوره أو تعديل حسابه، ومن تعديل دوره هو، ومن منح صلاحية لا يملكها. دالة `manage-user` ترفض إنشاء حساب بدور مدير النظام أو تغيير كلمة مروره أو إيقافه إلا من مدير النظام. | `supabase/migrations/20260101003600_patch_36_security_fixes.sql`، `20260101003610_patch_36b_error_codes.sql`، `supabase/functions/manage-user/index.ts` |
| H2 مخزن المرفقات مفتوح | القراءة والرفع حسب صلاحية `view` لقسم المستند، والحذف للمالك أو صاحب صلاحية `delete`. حد 25MB للمرفقات و5MB وأنواع صور فقط لصور المنتجات. | الترحيل 36 |
| M1 مكتبات بثغرات | `jspdf` 4.2.1، `react-router-dom` 7.18.8، `zod` 4.6.7 (مع `@hookform/resolvers` 5). استُبدلت `xlsx` بـ `write-excel-file`. نتيجة `npm audit`: 0 ثغرات. | `apps/web/package.json`، `src/lib/exportXlsx.ts` |
| M2 انتحال الإشعارات | لا يُعدَّل في `notifications` إلا عمود `is_read`. | الترحيل 36 |
| M3 لا سجل تدقيق لإدارة الحسابات | كل إنشاء/إعادة تعيين/إيقاف يُسجَّل في `audit_logs` باسم من نفّذه، والأخطاء الداخلية لا تُعاد للمستخدم. | `manage-user` |
| M4 كلمات مرور ضعيفة | الحد الأدنى للحسابات الجديدة وإعادة التعيين 10 أحرف. | `manage-user`، `UsersPage.tsx`، `SetupPage.tsx`، `config.toml` |
| L1 CORS مفتوح | قائمة نطاقات اختيارية عبر متغير `ALLOWED_ORIGINS` للدالة. | `manage-user` |
| L2 دوال قابلة للاستدعاء من anon | سُحبت من 3 دوال؛ بقيت `fn_needs_setup` و`fn_public_branding` لأن شاشة الدخول تحتاجهما. | الترحيل 36 |
| L3 CI | الـ Actions مثبّتة ببصمة commit، و`permissions: contents: read`، ومفتاح الترجمة لخطوة البناء فقط، وكلمة مرور عشوائية للـ keystore المؤقت. | `.github/workflows/build-apps.yml` |
| L4 تروسيات الأمان | CSP و X-Frame-Options و nosniff و Referrer-Policy و Permissions-Policy و HSTS. أدوات المطوّر مخفية في نسخة Electron المثبّتة، وتحقق المسار أدق. | `vercel.json` (الجذر و`apps/web`)، `apps/desktop/main.cjs` |
| L5 عتبات فصل المهام مكشوفة | `sod.*` و`sod_policies` للمخوّلين فقط. | الترحيل 36 |
| L6 `pg_trgm` في public | نُقلت إلى مخطط `extensions`. | الترحيل 36 |

## مهم عند تعديل `index.html`

سياسة CSP تسمح بالسكربتين المضمّنين في `apps/web/index.html` ببصمتهما فقط. إن عدّلت أياً منهما فسيفشل `npm run build` عمداً (`scripts/check-csp.mjs`) ويطبع البصمة الجديدة لتضعها في `script-src` داخل ملفي `vercel.json`.

## خطوات يدوية متبقية في لوحة Supabase

لا يمكن تغيير إعدادات Auth عبر SQL، لذا تحتاج هذه الخطوات منك:

1. **Authentication → Providers → Email → Password:** فعّل *Prevent use of leaked passwords*، واضبط *Minimum password length* على 10.
2. **Authentication → Multi-Factor:** فعّل TOTP، وفعّله لحسابي مدير النظام والإدارة العامة.
3. **اختياري — Edge Functions → manage-user → Secrets:** أضف `ALLOWED_ORIGINS` بنطاق موقعك (مثل `https://erp.example.com`) لقصر CORS عليه.

ملاحظة: كلمات المرور الحالية (6 أحرف فأكثر) ما زالت تعمل للدخول؛ الحد الجديد يُطبَّق عند الإنشاء وإعادة التعيين.
