# نصوص App Store Connect — هاشم للطيب

انسخ هذه النصوص عند إنشاء التطبيق في App Store Connect. التفاصيل والأسباب في تقرير جاهزية Apple.

## معلومات التطبيق

| الحقل | القيمة |
|---|---|
| الاسم | هاشم للطيب |
| العنوان الفرعي (Subtitle) | نظام إدارة المبيعات والمخزون |
| Bundle ID | `com.hashim.erp` |
| الفئة | Business |
| تصنيف العمر | 4+ (لا محتوى حساس في الاستبيان الجديد) |
| رابط سياسة الخصوصية | https://hashem-two.vercel.app/privacy |
| رابط الدعم | https://hashem-two.vercel.app/privacy (قسم التواصل) — أو صفحة/بريد الشركة |
| التشفير | معفى — HTTPS فقط (`ITSAppUsesNonExemptEncryption = NO` مضاف في التطبيق) |
| التوزيع المقترح | Custom App عبر Apple Business Manager (خاص بموظفي الشركة) |

## الوصف (English)

Hashem Perfumes ERP is the internal operations app for Hashem Perfumes staff. It runs the company's daily work across branches and kiosks:

- Point of sale that keeps working offline and syncs when the connection returns
- Barcode scanning with the camera to find products and sell faster
- Inventory, stock requests, transfers between branches and stock counts
- Approvals, purchases, expenses and branch accounts
- HR: attendance, leave and complaints
- Instant notifications for requests, approvals and alerts, even when the app is closed

Accounts are created by the company administrator. The app is for Hashem Perfumes employees only.

## الوصف (عربي)

تطبيق «هاشم للطيب» هو نظام العمل الداخلي لموظفي الشركة في الفروع والبوثات:

- نقطة بيع تعمل دون اتصال وتزامن البيانات عند عودة الإنترنت
- مسح باركود المنتجات بالكاميرا للبيع والبحث بسرعة
- المخزون وطلبات البضاعة والتحويلات بين الفروع والجرد
- الاعتمادات والمشتريات والمصروفات وحسابات الفروع
- الموارد البشرية: الحضور والإجازات والشكاوى
- إشعارات فورية للطلبات والاعتمادات والتنبيهات حتى والتطبيق مغلق

الحسابات ينشئها مدير النظام في الشركة، والتطبيق مخصص لموظفي «هاشم للطيب» فقط.

## الكلمات المفتاحية (Keywords)

`ERP,POS,inventory,perfume,oud,sales,barcode,branches,نقطة بيع,مخزون`

## ملاحظات المراجعة (App Review Notes) — بالإنجليزية

> This is an internal business app for employees of Hashem Perfumes (perfume and oud retailer). Accounts are created by the company administrator; there is no public sign-up, so in-app account creation is not offered. Users can request account deletion from the account menu (tap the name at the top → "Request account deletion"); the request is sent to the administrator.
>
> Demo account (sample data, sample branch):
> Username: [اسم المستخدم]
> Password: [كلمة المرور]
>
> Native features to review:
> 1. Barcode scanning: Point of Sale → tap the barcode icon → camera opens (used only for scanning; nothing is stored).
> 2. Offline point of sale: turn on Airplane Mode, open Point of Sale and complete a sale; it syncs automatically when back online.
> 3. Push notifications: allow notifications after sign-in. Work notifications (stock requests, approvals, alerts) arrive even when the app is closed. They are never used for marketing.
> 4. File sharing: Reports → export a report as PDF/Excel and share it with the iOS share sheet.
>
> The interface is in Arabic; tap the "EN" button in the top bar to switch to English.
> Privacy policy: https://hashem-two.vercel.app/privacy

## إجابات «خصوصية التطبيق» (App Privacy)

- **هل تجمع بيانات؟** نعم. **هل تُستخدم للتتبع؟** لا.
- كل الأنواع التالية: مرتبطة بهوية المستخدم، والغرض «App Functionality» فقط:
  - Contact Info: Name, Phone Number, Email Address
  - Identifiers: User ID, Device ID
  - Usage Data: Product Interaction
  - User Content: Other User Content (الفواتير والمرفقات وبيانات العمل)
- لا إعلانات، ولا تحليلات من طرف ثالث، ولا بيع بيانات.

## قبل التقديم (يدوياً)

1. أنشئ من شاشة «المستخدمون» حساباً للمراجعة بدور «موظف المبيعات» في فرع تجريبي فيه منتجات وهمية.
2. من «الأجهزة وسجل الدخول» ← «الإعداد» أضف هذا الحساب إلى «حسابات مستثناة من موافقة الأجهزة».
3. اكتب اسم المستخدم وكلمة المرور في حقل Demo Account في App Store Connect (وليس في أي ملف).
4. التقط لقطات الشاشة من هذا الحساب فقط.
