-- patch_32: سقف الخصم، الرمز والباركود التلقائي، استلام التحويلات، حدود المبالغ الكبيرة، حجب الأرباح
-- كل الدوال الجديدة: security definer + search_path ثابت + سحب التنفيذ من public/anon.

-- ───────── 1) دوال مساعدة للأدوار ─────────
create or replace function public.auth_role_code() returns text
language sql stable security definer set search_path = public as $$
  select r.code from public.profiles p join public.roles r on r.id = p.role_id where p.id = auth.uid() and p.is_active $$;

create or replace function public.can_see_profit() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(public.auth_role_code() in ('super_admin', 'accountant'), false) $$;

create or replace function public.is_discount_manager() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(public.auth_role_code() in ('super_admin', 'head_office'), false) $$;

create or replace function public.is_large_amount_role() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(public.auth_role_code() in ('super_admin', 'head_office', 'accountant'), false) $$;

-- مدير الفرع (فرعه وأكشاكه) ومدير المخزن فقط يستلمون التحويلات؛ مدير النظام والإدارة الرئيسية لا
create or replace function public.internal_can_receive_at(p_branch uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select p_branch is not null and coalesce(case public.auth_role_code()
    when 'warehouse_manager' then exists (select 1 from public.branches b where b.id = p_branch)
    when 'branch_manager' then (p_branch = public.auth_branch_id()
         or exists (select 1 from public.branches k where k.id = p_branch and k.is_kiosk and k.parent_branch_id = public.auth_branch_id()))
    else false end, false) $$;

-- ───────── 2) سقف الخصم في نقطة البيع ─────────
insert into public.settings (key, value, branch_id)
select 'pos.discount_percent', '{"enabled": false, "percent": 10}'::jsonb, null
 where not exists (select 1 from public.settings where key = 'pos.discount_percent');

create or replace function public.trg_settings_admin_only() returns trigger
language plpgsql security definer set search_path = public as $$
declare k text := coalesce(new.key, old.key); p numeric;
begin
  if auth.uid() is null then return coalesce(new, old); end if;
  if k = 'tax.prices_include' and not public.is_super_admin() then raise exception 'FORBIDDEN'; end if;
  if k = 'pos.discount_percent' then
    if tg_op = 'DELETE' or not public.is_discount_manager() then raise exception 'FORBIDDEN'; end if;
    if coalesce((new.value ->> 'enabled')::boolean, false) then
      p := (new.value ->> 'percent')::numeric;
      if p is null or p < 10 or p > 100 or p <> trunc(p) then raise exception 'INVALID_DISCOUNT_PERCENT'; end if;
    end if;
  end if;
  if tg_op = 'UPDATE' and new.key = 'tax.prices_include' then
    perform public.internal_notify('tax_mode', 'تغيير طريقة احتساب الضريبة',
      case when (new.value ->> 'value')::boolean then 'الأسعار شاملة الضريبة' else 'الضريبة تُضاف فوق السعر' end,
      'settings', new.id, null, array['super_admin','head_office','accountant']);
  end if;
  return coalesce(new, old);
end $$;

create or replace function public.fn_set_pos_discount(p_enabled boolean, p_percent numeric) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v jsonb;
begin
  if auth.uid() is null or not public.is_discount_manager() then raise exception 'FORBIDDEN'; end if;
  if p_enabled is null then raise exception 'INVALID_INPUT'; end if;
  if p_enabled and (p_percent is null or p_percent < 10 or p_percent > 100 or p_percent <> trunc(p_percent)) then
    raise exception 'INVALID_DISCOUNT_PERCENT';
  end if;
  v := jsonb_build_object('enabled', p_enabled, 'percent', coalesce(p_percent,
        (select (value ->> 'percent')::numeric from public.settings where key = 'pos.discount_percent' and branch_id is null limit 1), 10));
  update public.settings set value = v where key = 'pos.discount_percent' and branch_id is null;
  if not found then insert into public.settings (key, value, branch_id) values ('pos.discount_percent', v, null); end if;
  perform public.internal_audit('settings', 'update', 'settings', null, null, v);
  perform public.internal_notify('pos_discount', 'تحديث سقف الخصم في نقاط البيع',
    case when p_enabled then 'السقف الجديد ' || (v ->> 'percent') || '٪' else 'تم إيقاف الخصم' end,
    'settings', null, null, array['branch_manager','kiosk','sales_staff','head_office','super_admin']);
  return v;
end $$;

-- الخصم فوق السقف لا يتجاوزه إلا مدير النظام والإدارة الرئيسية
create or replace function public.trg_sod_pos_discount() returns trigger
language plpgsql security definer set search_path = public as $$
declare s jsonb; v_allowed numeric := 0; v_pct numeric;
begin
  if coalesce(new.subtotal, 0) <= 0 or coalesce(new.discount, 0) <= 0 or auth.uid() is null then return new; end if;
  if tg_op = 'UPDATE' and new.discount = old.discount and new.subtotal = old.subtotal then return new; end if;
  if public.is_discount_manager() then return new; end if;
  select value into s from public.settings where key = 'pos.discount_percent' and branch_id is null limit 1;
  if coalesce((s ->> 'enabled')::boolean, false) then v_allowed := (s ->> 'percent')::numeric; end if;
  v_pct := round(new.discount / (new.subtotal + case when coalesce(new.prices_include_tax, false) then coalesce(new.tax_amount, 0) else 0 end) * 100, 2);
  if v_pct > v_allowed + 0.01 then raise exception 'DISCOUNT_LIMIT: %', v_allowed; end if;
  return new;
end $$;

delete from public.sod_policies where key = 'pos_discount';
delete from public.role_permissions rp using public.permissions p, public.roles r
 where rp.permission_id = p.id and rp.role_id = r.id and p.module = 'discounts' and p.action = 'approve';

-- ───────── 3) الرمز والباركود التلقائي ─────────
create sequence if not exists public.product_sku_seq;
create sequence if not exists public.product_barcode_seq;

create or replace function public.internal_ean13(p_body text) returns text
language plpgsql immutable set search_path = public as $$
declare s int := 0; i int;
begin
  for i in 1..12 loop s := s + substr(p_body, i, 1)::int * case when i % 2 = 1 then 1 else 3 end; end loop;
  return p_body || ((10 - s % 10) % 10)::text;
end $$;

create or replace function public.internal_next_product_sku() returns text
language plpgsql security definer set search_path = public as $$
declare v text;
begin
  loop
    v := 'P' || lpad(nextval('public.product_sku_seq')::text, 6, '0');
    exit when not exists (select 1 from public.products where sku = v);
  end loop;
  return v;
end $$;

create or replace function public.internal_next_product_barcode() returns text
language plpgsql security definer set search_path = public as $$
declare v text;
begin
  loop
    v := public.internal_ean13('299' || lpad(nextval('public.product_barcode_seq')::text, 9, '0'));
    exit when not exists (select 1 from public.products where barcode = v);
  end loop;
  return v;
end $$;

create or replace function public.trg_product_autocodes() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if nullif(btrim(new.sku), '') is null then
    new.sku := case when tg_op = 'UPDATE' then old.sku else public.internal_next_product_sku() end;
  end if;
  if nullif(btrim(new.barcode), '') is null then
    new.barcode := coalesce(case when tg_op = 'UPDATE' then old.barcode end, public.internal_next_product_barcode());
  end if;
  return new;
end $$;
drop trigger if exists a_autocodes on public.products;
create trigger a_autocodes before insert or update on public.products for each row execute function public.trg_product_autocodes();

-- توليد باركود للمنتجات الحالية التي لا تملكه (لا يمس الباركودات الموجودة)
update public.products set barcode = public.internal_next_product_barcode() where nullif(btrim(barcode), '') is null;

-- ───────── 4) الطلبات والتحويلات والاستلام ─────────
do $$
declare d text;
begin
  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'fn_approve_request' and p.pronamespace = 'public'::regnamespace;
  if position('if not public.has_permission(''requests'',''approve'') then raise exception ''FORBIDDEN'';' in d) = 0 then raise exception 'pattern fn_approve_request'; end if;
  d := replace(d, 'if not public.has_permission(''requests'',''approve'') then raise exception ''FORBIDDEN'';',
    'if not public.is_discount_manager() then raise exception ''FORBIDDEN'';');
  execute d;

  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'fn_create_transfer' and p.pronamespace = 'public'::regnamespace;
  if position('if not public.has_permission(''transfers'',''create'') then raise exception ''FORBIDDEN'';' in d) = 0 then raise exception 'pattern fn_create_transfer'; end if;
  d := replace(d, 'if not public.has_permission(''transfers'',''create'') then raise exception ''FORBIDDEN'';',
    'if not public.has_permission(''transfers'',''create'') then raise exception ''FORBIDDEN''; end if; '
    || 'if nullif(p ->> ''request_id'', '''') is not null and not public.is_discount_manager() then raise exception ''FORBIDDEN_REQUEST_TRANSFER'';');
  execute d;

  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'fn_analytics' and p.pronamespace = 'public'::regnamespace;
  if position('v_cost boolean := public.internal_can_view_cost();' in d) = 0 then raise exception 'pattern fn_analytics'; end if;
  d := replace(d, 'v_cost boolean := public.internal_can_view_cost();', 'v_cost boolean := public.internal_can_view_cost() and public.can_see_profit();');
  execute d;

  select pg_get_functiondef(p.oid) into d from pg_proc p where p.proname = 'fn_approval_decide' and p.pronamespace = 'public'::regnamespace;
  if position('if not public.has_permission(coalesce(pol.approve_module, ''settings''), ''approve'') then raise exception ''FORBIDDEN''; end if;' in d) = 0 then raise exception 'pattern fn_approval_decide'; end if;
  d := replace(d, 'if not public.has_permission(coalesce(pol.approve_module, ''settings''), ''approve'') then raise exception ''FORBIDDEN''; end if;',
    'if not public.is_large_amount_role() or not public.has_permission(coalesce(pol.approve_module, ''settings''), ''approve'') then raise exception ''FORBIDDEN''; end if;');
  execute d;
end $$;

create or replace function public.fn_receive_transfer(p_transfer uuid, p_items jsonb default null) returns text
language plpgsql security definer set search_path = public as $$
declare
  t public.stock_transfers%rowtype; i public.stock_transfer_items%rowtype;
  v_rec numeric; v_note text; v_goods numeric := 0; v_has_diff boolean := false; v_status transfer_status;
begin
  if not public.has_permission('transfers','update') then raise exception 'FORBIDDEN'; end if;
  select * into t from public.stock_transfers where id = p_transfer for update;
  if not found then raise exception 'TRANSFER_NOT_FOUND'; end if;
  if t.status not in ('issued','in_transit') then raise exception 'INVALID_STATUS: %', t.status; end if;
  if not public.internal_can_receive_at(t.to_branch_id) then raise exception 'FORBIDDEN_RECEIVER'; end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then raise exception 'RECONCILE_REQUIRED'; end if;

  for i in select * from public.stock_transfer_items where transfer_id = t.id loop
    v_rec := null; v_note := null;
    select (e ->> 'qty_received')::numeric, e ->> 'diff_note' into v_rec, v_note
      from jsonb_array_elements(p_items) e where (e ->> 'item_id')::uuid = i.id limit 1;
    if v_rec is null then raise exception 'RECONCILE_REQUIRED'; end if;
    if v_rec < 0 or v_rec > i.qty_sent then raise exception 'INVALID_RECEIVED_QTY'; end if;
    if v_rec <> i.qty_sent then v_has_diff := true; end if;

    update public.stock_transfer_items set qty_received = v_rec, diff_note = v_note where id = i.id;
    if v_rec > 0 then
      insert into public.stock_movements (branch_id, product_id, movement_type, qty_in, unit_cost, lot_price, ref_type, ref_id)
      values (t.to_branch_id, i.product_id, 'transfer_in', v_rec, i.unit_cost, i.lot_price, 'stock_transfers', t.id);
    end if;
    v_goods := v_goods + v_rec * i.wholesale_price;
  end loop;

  if v_goods > 0 then
    insert into public.branch_ledger (branch_id, entry_type, debit, ref_type, ref_id)
    values (t.to_branch_id, 'goods_received', v_goods, 'stock_transfers', t.id);
  end if;

  v_status := case when v_has_diff then 'has_difference' else 'received' end;
  update public.stock_transfers set status = v_status, received_by = auth.uid(), received_at = now() where id = t.id;
  if t.request_id is not null then
    update public.stock_requests set status = 'received' where id = t.request_id and status in ('issued','in_transit');
  end if;
  if v_has_diff then
    perform public.internal_notify('receive_difference', 'اختلاف في استلام تحويل ' || t.transfer_no,
      'الكميات المستلمة تختلف عن المرسلة', 'stock_transfers', t.id, t.to_branch_id, array['warehouse_manager','head_office']);
  end if;
  return v_status::text;
end $$;

-- ───────── 5) المبالغ الكبيرة ضمن فصل المهام ─────────
insert into public.sod_policies (key, label, kind, enabled, threshold, unit, approve_module, description, sort) values
  ('sale_large',    'مبلغ بيع كبير',  'limit', false, 1000, 'amount', null, 'فاتورة البيع فوق هذا المبلغ لا يُنفذها إلا مدير النظام أو الإدارة الرئيسية أو المحاسب', 210),
  ('payment_large', 'دفعة مورد كبيرة', 'limit', false, 500,  'amount', null, 'دفعة المورد فوق هذا المبلغ لا يُنفذها إلا مدير النظام أو الإدارة الرئيسية أو المحاسب', 220)
on conflict (key) do nothing;

create or replace function public.trg_large_amount() returns trigger
language plpgsql security definer set search_path = public as $$
declare pol public.sod_policies%rowtype; v_amt numeric; v_key text;
begin
  if auth.uid() is null or public.internal_sod_bypassed() or public.is_large_amount_role() then return new; end if;
  if tg_table_name = 'sales_invoices' then
    v_key := 'sale_large'; v_amt := new.total;
    if tg_op = 'UPDATE' and new.total is not distinct from old.total then return new; end if;
  else
    v_key := 'payment_large'; v_amt := new.amount;
  end if;
  select * into pol from public.sod_policies where key = v_key;
  if found and pol.enabled and coalesce(v_amt, 0) > pol.threshold then raise exception 'LARGE_AMOUNT_ROLE: %', pol.threshold; end if;
  return new;
end $$;
drop trigger if exists large_amount on public.sales_invoices;
create trigger large_amount before insert or update on public.sales_invoices for each row execute function public.trg_large_amount();
drop trigger if exists large_amount on public.supplier_payments;
create trigger large_amount before insert on public.supplier_payments for each row execute function public.trg_large_amount();

-- الاعتمادات: الإشعار والاعتماد لمدير النظام والإدارة الرئيسية والمحاسب فقط
create or replace function public.internal_sod_gate(p_key text, p_action text, p jsonb, p_branch uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare pol public.sod_policies%rowtype; v_amt numeric; v_id uuid; v_no text; v_br text;
begin
  if public.internal_sod_bypassed() or auth.uid() is null then return null; end if;
  select * into pol from public.sod_policies where key = p_key;
  if not found or not pol.enabled or pol.kind <> 'approval' then return null; end if;
  if public.is_super_admin() then return null; end if;
  v_amt := public.internal_sod_amount(p_key, p);
  if v_amt <= 0 and pol.threshold > 0 then return null; end if;
  if v_amt <= pol.threshold and not (pol.threshold = 0 and v_amt >= 0) then return null; end if;

  begin
    perform set_config('app.sod_bypass', 'on', true);
    execute format('select public.%I($1)', p_action) using p;
    raise exception 'SOD_DRYRUN_OK';
  exception when others then
    perform set_config('app.sod_bypass', '', true);
    if sqlerrm <> 'SOD_DRYRUN_OK' then raise; end if;
  end;

  insert into public.approval_requests (module, action, payload, amount, branch_id, summary, status)
  values (p_key, p_action, p, v_amt, p_branch, public.internal_sod_summary(p_key, p), 'pending')
  returning id, request_no into v_id, v_no;

  select name into v_br from public.branches where id = p_branch;
  perform public.internal_notify('approval_pending', 'طلب اعتماد ' || v_no || ': ' || pol.label,
    coalesce(v_br || ' · ', '') || 'القيمة ' || v_amt || ' — بانتظار اعتمادك', 'approval_requests', v_id, null,
    array['head_office', 'accountant', 'super_admin']);
  return jsonb_build_object('pending_approval', true, 'approval_id', v_id, 'request_no', v_no, 'amount', v_amt, 'threshold', pol.threshold, 'label', pol.label);
end $$;

-- ───────── 6) الأرباح والخسائر: مدير النظام والمحاسب فقط ─────────
delete from public.role_permissions rp using public.permissions p, public.roles r
 where rp.permission_id = p.id and rp.role_id = r.id and p.module = 'profit_loss' and r.code in ('head_office', 'branch_manager');

create or replace function public.fn_income_statement(p_from date, p_to date, p_branch uuid default null)
returns table(account_id uuid, account_code text, account_name text, account_type account_type, parent_id uuid, amount numeric)
language sql stable set search_path = public as $$
  with x as (
    select l.account_id, sum(l.debit) as dr, sum(l.credit) as cr
      from public.journal_lines l join public.journal_entries e on e.id = l.entry_id
     where e.entry_date between p_from and p_to and (p_branch is null or l.branch_id = p_branch)
       and coalesce(e.source_type, '') <> 'fiscal_years'
     group by l.account_id
  )
  select a.id, a.code, a.name, a.account_type, a.parent_id,
         coalesce(case when a.account_type = 'revenue' then x.cr - x.dr else x.dr - x.cr end, 0)
    from public.accounts a left join x on x.account_id = a.id
   where a.account_type in ('revenue', 'expense') and not a.is_group and public.can_see_profit()
   order by a.code
$$;

-- ───────── 7) الصلاحيات على الدوال ─────────
revoke all on function public.auth_role_code(), public.can_see_profit(), public.is_discount_manager(), public.is_large_amount_role(),
  public.internal_can_receive_at(uuid), public.internal_ean13(text), public.internal_next_product_sku(), public.internal_next_product_barcode(),
  public.trg_product_autocodes(), public.trg_large_amount(), public.fn_set_pos_discount(boolean, numeric) from public, anon, authenticated;
grant execute on function public.auth_role_code(), public.can_see_profit() to authenticated;   -- can_see_profit يُستدعى من دالة invoker
grant execute on function public.fn_set_pos_discount(boolean, numeric) to authenticated;
revoke all on function public.fn_income_statement(date, date, uuid) from public, anon;
grant execute on function public.fn_income_statement(date, date, uuid) to authenticated;
