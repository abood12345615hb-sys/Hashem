# النسخة التجريبية على Hostinger

هذا الفرع (`hostinger-trial`) منفصل عن `main`: لا يُدمج فيه، ولا يؤثر على الموقع أو القاعدة الفعلية.

- السيرفر يسحب هذا الفرع كل دقيقتين ويطبّق الجديد (`agent.sh`): الإعدادات، ودوال `supabase/functions`، وملفات `supabase/migrations` الأحدث من `db/baseline`.
- `db/` هيكل قاعدة النظام وبياناته المرجعية (الأدوار والصلاحيات وشجرة الحسابات) بلا بيانات عمل.
- الأسرار تُولَّد على السيرفر في `/opt/supabase/.env` ولا تُرفع هنا.
- الحالة: `https://API_HOST/hashem/status.json` — والسجل على السيرفر: `/var/log/hashem-deploy.log`.
- دخول لوحة Studio على السيرفر: `cat /root/supabase-studio.txt`
