-- خصم نقطة البيع: إيقاف كامل (off) أو سقف للكاشير (cap) أو خصم موحد تلقائي للجميع (all)

create or replace function public.fn_set_pos_discount_mode(p_mode text, p_percent numeric default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v jsonb; old jsonb;
begin
  if auth.uid() is null or not public.is_discount_manager() then raise exception 'FORBIDDEN'; end if;
  if p_mode is null or p_mode not in ('off', 'cap', 'all') then raise exception 'INVALID_INPUT'; end if;
  if p_mode <> 'off' and (p_percent is null or p_percent <> trunc(p_percent) or p_percent > 100
      or p_percent < case when p_mode = 'cap' then 10 else 1 end) then
    raise exception 'INVALID_DISCOUNT_PERCENT';
  end if;
  select value into old from public.settings where key = 'pos.discount_percent' and branch_id is null limit 1;
  v := jsonb_build_object(
    'mode', p_mode,
    'enabled', p_mode = 'cap',
    'percent', case when p_mode = 'cap' then p_percent else coalesce((old ->> 'percent')::numeric, 10) end,
    'global_percent', case when p_mode = 'all' then p_percent else coalesce((old ->> 'global_percent')::numeric, 10) end);
  update public.settings set value = v where key = 'pos.discount_percent' and branch_id is null;
  if not found then insert into public.settings (key, value, branch_id) values ('pos.discount_percent', v, null); end if;
  perform public.internal_audit('settings', 'update', 'settings', null, null, v);
  perform public.internal_notify('pos_discount', 'تحديث خصم نقاط البيع',
    case p_mode when 'off' then 'تم إيقاف الخصم' when 'cap' then 'سقف خصم الكاشير ' || p_percent || '٪' else 'خصم موحد للجميع ' || p_percent || '٪' end,
    'settings', null, null, array['branch_manager','kiosk','sales_staff','head_office','super_admin']);
  return v;
end $$;

create or replace function public.trg_sod_pos_discount() returns trigger
language plpgsql security definer set search_path = public as $$
declare s jsonb; v_mode text; v_allowed numeric := 0; v_base numeric;
begin
  if coalesce(new.subtotal, 0) <= 0 or coalesce(new.discount, 0) <= 0 or auth.uid() is null then return new; end if;
  if tg_op = 'UPDATE' and new.discount = old.discount and new.subtotal = old.subtotal then return new; end if;
  select value into s from public.settings where key = 'pos.discount_percent' and branch_id is null limit 1;
  v_mode := coalesce(s ->> 'mode', 'cap');
  -- الإيقاف والخصم الموحد يسريان على الجميع، أما السقف فيتجاوزه المدير
  if v_mode = 'cap' then
    if public.is_discount_manager() then return new; end if;
    if coalesce((s ->> 'enabled')::boolean, false) then v_allowed := (s ->> 'percent')::numeric; end if;
  elsif v_mode = 'all' then
    v_allowed := coalesce((s ->> 'global_percent')::numeric, 0);
  end if;
  v_base := new.subtotal + case when coalesce(new.prices_include_tax, false) then coalesce(new.tax_amount, 0) else 0 end;
  if new.discount > v_base * v_allowed / 100 + 0.002 then raise exception 'DISCOUNT_LIMIT: %', v_allowed; end if;
  return new;
end $$;

revoke all on function public.fn_set_pos_discount_mode(text, numeric) from public, anon;
grant execute on function public.fn_set_pos_discount_mode(text, numeric) to authenticated;
