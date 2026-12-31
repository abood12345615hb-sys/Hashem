-- ما لا يشمله تفريغ مخطط public: المرفقات والصور، التحديث الفوري، المهام المجدولة.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('attachments', 'attachments', false, 26214400, null),
  ('product-images', 'product-images', true, 5242880, array['image/jpeg','image/png','image/webp','image/gif','image/avif'])
on conflict (id) do nothing;

create policy attachments_read on storage.objects for select to authenticated
  using (bucket_id = 'attachments' and public.has_permission(public.internal_attachment_module(name), 'view'));
create policy attachments_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'attachments' and public.has_permission(public.internal_attachment_module(name), 'view'));
create policy attachments_update on storage.objects for update to authenticated
  using (bucket_id = 'attachments' and owner_id = (select auth.uid())::text)
  with check (bucket_id = 'attachments' and owner_id = (select auth.uid())::text);
create policy attachments_delete on storage.objects for delete to authenticated
  using (bucket_id = 'attachments' and (owner_id = (select auth.uid())::text or public.has_permission(public.internal_attachment_module(name), 'delete')));
create policy product_images_read on storage.objects for select to authenticated using (bucket_id = 'product-images');
create policy product_images_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'product-images' and public.has_permission('products', 'update'));
create policy product_images_update on storage.objects for update to authenticated
  using (bucket_id = 'product-images' and public.has_permission('products', 'update'));
create policy product_images_delete on storage.objects for delete to authenticated
  using (bucket_id = 'product-images' and public.has_permission('products', 'update'));

do $$ begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then create publication supabase_realtime; end if;
end $$;
alter publication supabase_realtime add table public.notifications, public.stock_balances, public.stock_requests, public.stock_transfers,
  public.vouchers, public.cheques, public.sales_orders, public.purchase_orders, public.leave_requests, public.user_devices;

select cron.schedule('nightly_integrity_check', '15 2 * * *', 'select public.fn_integrity_check_run();');

-- نفس القيم الافتراضية في Supabase السحابي: ملفات supabase/migrations اللاحقة تعتمد عليها (RLS هو الحاجز)
alter default privileges for role postgres in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges for role postgres in schema public grant all on sequences to anon, authenticated, service_role;
alter default privileges for role postgres in schema public grant all on functions to anon, authenticated, service_role;
create event trigger ensure_rls on ddl_command_end when tag in ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO') execute function public.rls_auto_enable();
