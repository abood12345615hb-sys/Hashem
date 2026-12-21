-- patch 48b: فحص آخر إصدار منشور كل 10 دقائق
select cron.schedule('app_release_poll', '*/10 * * * *', 'select public.fn_app_release_poll();');
