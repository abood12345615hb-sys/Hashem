# خادم البيانات الرسمي على Hostinger

الموقع `https://hashem-two.vercel.app` والتطبيقات تتصل بهذا السيرفر (`apps/web/.env.production`).

- السيرفر يسحب فرع `main` كل دقيقتين ويطبّق الجديد (`agent.sh`): الإعدادات، ودوال `supabase/functions`، وملفات `supabase/migrations` الأحدث من `db/baseline`.
- `db/` هيكل قاعدة النظام وبياناته المرجعية (الأدوار والصلاحيات وشجرة الحسابات) بلا بيانات عمل؛ يُحمَّل مرة واحدة على قاعدة فارغة.
- الأسرار تُولَّد على السيرفر في `/opt/supabase/.env` ولا تُرفع هنا.
- الحالة: `https://API_HOST/hashem/status.json` — والسجل على السيرفر: `/var/log/hashem-deploy.log`.
- دخول لوحة Studio على السيرفر: `cat /root/supabase-studio.txt`
