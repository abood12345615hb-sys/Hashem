// نص سياسة الخصوصية (عربي + إنجليزي). مكانه داخل i18n/ لأنه نص قانوني مكتوب باللغتين ولا يمر بالترجمة الآلية.
// عند تغيير طريقة جمع البيانات حدّث النص وتاريخ «آخر تحديث».
export const PRIVACY_UPDATED = '2026-12-20'

type Section = { h: string; p: string[] }
export const PRIVACY: Record<'ar' | 'en', { title: string; updated: string; intro: string; sections: Section[] }> = {
  ar: {
    title: 'سياسة الخصوصية',
    updated: 'آخر تحديث',
    intro: 'نظام «هاشم للطيب» نظام داخلي لإدارة أعمال الشركة (المبيعات والمخزون والحسابات والموارد البشرية)، ويستخدمه موظفو الشركة بحسابات تنشئها الإدارة. توضح هذه السياسة البيانات التي يجمعها النظام وتطبيقاته على Android و iOS وويندوز والموقع، ولماذا، وكيف نحميها.',
    sections: [
      { h: 'البيانات التي نجمعها', p: [
        'بيانات الحساب: الاسم، واسم المستخدم، ورقم الهاتف أو البريد إن وُجد، والدور الوظيفي والفرع.',
        'بيانات العمل التي يدخلها المستخدم: الفواتير والمبيعات والمخزون والمصروفات والحضور والإجازات والشكاوى والمرفقات.',
        'بيانات الجهاز والأمان: معرّف جهاز ينشئه التطبيق، ونوع الجهاز والمتصفح، وعنوان IP، وسجل الدخول والعمليات.',
        'رمز الإشعارات: معرّف يصدره نظام التشغيل لإيصال الإشعارات إلى جهازك، فقط إن سمحت بالإشعارات.',
        'الكاميرا: تُستخدم لمسح الباركود فقط، وتتم المعالجة على الجهاز نفسه ولا تُحفظ الصور ولا تُرسل.',
      ] },
      { h: 'لماذا نستخدمها', p: [
        'لتشغيل النظام وتقديم وظائفه، وحماية الحسابات من الدخول غير المصرح به، وتسجيل العمليات للمراجعة والمحاسبة، وإرسال إشعارات العمل (طلبات، اعتمادات، تنبيهات).',
        'لا نستخدم البيانات للإعلانات، ولا نتتبعك عبر تطبيقات أو مواقع أخرى، ولا نبيع أي بيانات.',
      ] },
      { h: 'مع من نشاركها', p: [
        'نعتمد على مزودي خدمة يعالجون البيانات نيابة عنا فقط: Supabase (قاعدة البيانات وتسجيل الدخول)، و Google Firebase Cloud Messaging (إيصال الإشعارات)، و Vercel (استضافة الموقع).',
        'لا نشارك البيانات مع أي طرف آخر إلا إذا ألزمنا القانون بذلك.',
      ] },
      { h: 'مدة الاحتفاظ', p: [
        'نحتفظ ببيانات الحساب ما دام الحساب نشطاً. السجلات المالية والفواتير يُحتفظ بها المدة التي يفرضها القانون حتى بعد حذف الحساب.',
      ] },
      { h: 'حقوقك وحذف الحساب', p: [
        'يمكنك طلب الاطلاع على بياناتك أو تصحيحها عبر مدير النظام في الشركة.',
        'يمكنك طلب حذف حسابك من داخل التطبيق: قائمة الحساب (اسمك أعلى الشاشة) ← «طلب حذف حسابي». يصل الطلب إلى مدير النظام ليحذف الحساب وبياناته الشخصية.',
        'يمكنك إيقاف الإشعارات في أي وقت من قائمة الإشعارات أو من إعدادات جهازك.',
      ] },
      { h: 'الحماية', p: [
        'تنتقل البيانات مشفّرة (HTTPS)، والوصول إليها محكوم بصلاحيات كل دور، مع إمكانية اعتماد الأجهزة الجديدة وتسجيل كل العمليات الحساسة.',
      ] },
      { h: 'الأطفال', p: ['النظام مخصص لموظفي الشركة وليس موجهاً للأطفال.'] },
      { h: 'التواصل', p: ['لأي استفسار عن الخصوصية تواصل مع مدير النظام أو إدارة شركة «هاشم للطيب».'] },
    ],
  },
  en: {
    title: 'Privacy Policy',
    updated: 'Last updated',
    intro: 'Hashem Perfumes ERP is an internal business system (sales, inventory, accounting and HR) used by company employees with accounts created by management. This policy explains what data the system and its Android, iOS, Windows and web apps collect, why, and how it is protected.',
    sections: [
      { h: 'Data we collect', p: [
        'Account data: name, username, phone number or email if provided, job role and branch.',
        'Work data entered by users: invoices, sales, inventory, expenses, attendance, leave, complaints and attachments.',
        'Device and security data: an app-generated device identifier, device and browser type, IP address, and sign-in and activity logs.',
        'Notification token: an identifier issued by the operating system to deliver notifications to your device, only if you allow notifications.',
        'Camera: used only to scan barcodes. Processing happens on the device; images are never stored or sent.',
      ] },
      { h: 'How we use it', p: [
        'To operate the system and its features, protect accounts from unauthorized access, keep an audit trail for accounting and review, and send work notifications (requests, approvals, alerts).',
        'We do not use data for advertising, do not track you across other apps or websites, and do not sell any data.',
      ] },
      { h: 'Who we share it with', p: [
        'We rely on service providers that process data only on our behalf: Supabase (database and sign-in), Google Firebase Cloud Messaging (notification delivery) and Vercel (website hosting).',
        'We do not share data with anyone else unless required by law.',
      ] },
      { h: 'Retention', p: [
        'Account data is kept while the account is active. Financial records and invoices are kept for the period required by law, even after an account is deleted.',
      ] },
      { h: 'Your rights and account deletion', p: [
        'You can ask the company system administrator to access or correct your data.',
        'You can request deletion of your account inside the app: account menu (your name at the top) → “Request account deletion”. The request goes to the system administrator, who deletes the account and its personal data.',
        'You can turn off notifications at any time from the notifications menu or your device settings.',
      ] },
      { h: 'Security', p: [
        'Data is encrypted in transit (HTTPS), access is limited by role permissions, new devices can require approval, and sensitive actions are logged.',
      ] },
      { h: 'Children', p: ['The system is intended for company employees and is not directed to children.'] },
      { h: 'Contact', p: ['For privacy questions, contact the system administrator or the management of Hashem Perfumes.'] },
    ],
  },
}
