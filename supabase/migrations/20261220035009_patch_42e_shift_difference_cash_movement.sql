-- Patch 42/هـ — فرق إغلاق الوردية يُسجَّل في حركات الصندوق أيضاً، لا في الدفاتر وحدها
--   وطريقة الدفع الافتراضية تُملأ تلقائياً لأي حركة نقدية بلا طريقة
create or replace function public.internal_default_cash_method()
returns uuid language sql stable security definer set search_path = public as $function$
  select id from public.payment_methods
   where is_cash and is_active and coalesce(currency_code, public.internal_base_currency()) = public.internal_base_currency()
   order by created_at
   limit 1
$function$;

create or replace function public.internal_post_shift_difference(p_shift uuid)
returns void language plpgsql security definer set search_path = public as $function$
declare s public.shifts%rowtype; v_d numeric; v_method uuid;
begin
  select * into s from public.shifts where id = p_shift;
  if not found or s.status <> 'closed' or coalesce(s.difference, 0) = 0 then return; end if;
  v_d := s.difference;   -- موجب = زيادة في الصندوق، سالب = عجز
  perform public.internal_post_je('shifts', p_shift::text, 'close', coalesce(s.closed_at::date, current_date), s.branch_id,
    case when v_d > 0 then 'زيادة صندوق وردية' else 'عجز صندوق وردية' end,
    jsonb_build_array(
      public.internal_line(public.internal_acc('cash_default'), greatest(v_d, 0), greatest(-v_d, 0), s.branch_id),
      public.internal_line(public.internal_acc('cash_difference'), greatest(-v_d, 0), greatest(v_d, 0), s.branch_id)));

  -- حركة نقدية مقابلة حتى يتطابق رصيد الصندوق في الدفاتر مع حركات الصندوق
  v_method := public.internal_default_cash_method();
  if v_method is not null and not exists (
       select 1 from public.cash_transactions where ref_type = 'shifts' and ref_id = p_shift and tx_type = 'settlement') then
    insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
    values (s.branch_id, s.id, v_method, 'settlement',
            (case when v_d > 0 then 'in' else 'out' end)::public.flow_direction, abs(v_d), 'shifts', p_shift);
  end if;
end $function$;

-- أي حركة نقدية بلا طريقة دفع تأخذ الطريقة النقدية الافتراضية
create or replace function public.trg_cash_tx_default_method()
returns trigger language plpgsql security definer set search_path = public as $function$
begin
  if new.payment_method_id is null then
    new.payment_method_id := public.internal_default_cash_method();
  end if;
  return new;
end $function$;

drop trigger if exists default_method on public.cash_transactions;
create trigger default_method before insert on public.cash_transactions
for each row execute function public.trg_cash_tx_default_method();

-- توحيد التقريب على 3 خانات في الشيكات (كان يقرّب لخانتين فيظهر 10.125 كـ 10.130)
create or replace function public.fn_register_cheque(p jsonb)
returns uuid language plpgsql security definer set search_path = public as $function$
declare
  v_dir text := p ->> 'direction'; v_party text := p ->> 'party_type';
  v_branch uuid := nullif(p ->> 'branch_id', '')::uuid;
  v_amount numeric := round(coalesce((p ->> 'amount')::numeric, 0), 3);
  v_date date := coalesce(nullif(p ->> 'cheque_date', '')::date, current_date);
  v_cust uuid := nullif(p ->> 'customer_id', '')::uuid; v_sup uuid := nullif(p ->> 'supplier_id', '')::uuid;
  v_counter uuid := nullif(p ->> 'counter_account_id', '')::uuid; v_cc uuid := nullif(p ->> 'cost_center_id', '')::uuid;
  v_id uuid; v_party_line jsonb; v_no text := nullif(trim(p ->> 'cheque_no'), '');
begin
  if not public.has_permission('cheques', 'create') then raise exception 'FORBIDDEN'; end if;
  if v_dir not in ('in','out') then raise exception 'INVALID_DIRECTION'; end if;
  if v_branch is null or not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if v_amount <= 0 then raise exception 'INVALID_AMOUNT'; end if;
  if v_no is null or nullif(p ->> 'due_date', '') is null then raise exception 'CHEQUE_DATA_REQUIRED'; end if;
  if (v_dir = 'in' and v_party not in ('customer','account')) or (v_dir = 'out' and v_party not in ('supplier','account')) then
    raise exception 'INVALID_PARTY';
  end if;
  if (v_party = 'customer' and v_cust is null) or (v_party = 'supplier' and v_sup is null) or (v_party = 'account' and v_counter is null) then
    raise exception 'PARTY_REQUIRED';
  end if;
  perform public.internal_assert_open(v_date);

  insert into public.cheques (cheque_no, direction, bank_name, cheque_date, due_date, amount, branch_id, party_type,
                              customer_id, supplier_id, counter_account_id, cost_center_id, note, payee_name)
  values (v_no, v_dir, nullif(p ->> 'bank_name', ''), v_date, (p ->> 'due_date')::date, v_amount, v_branch, v_party,
          case when v_party = 'customer' then v_cust end, case when v_party = 'supplier' then v_sup end,
          case when v_party = 'account' then v_counter end, v_cc, nullif(p ->> 'note', ''), nullif(trim(p ->> 'payee_name'), ''))
  returning id into v_id;

  v_party_line := case v_party
    when 'customer' then public.internal_line(public.internal_acc('receivables'), 0, v_amount, v_branch, 'شيك ' || v_no, 'customer', v_cust)
    when 'supplier' then public.internal_line(public.internal_acc('payables'), v_amount, 0, v_branch, 'شيك ' || v_no, 'supplier', v_sup)
    else public.internal_line_cc(v_counter, case when v_dir = 'out' then v_amount else 0 end,
                                 case when v_dir = 'in' then v_amount else 0 end, v_branch, 'شيك ' || v_no, null, null, v_cc) end;
  perform public.internal_post_je('cheques', v_id::text, 'register', v_date, v_branch,
    case v_dir when 'in' then 'شيك وارد ' else 'شيك صادر ' end || v_no,
    jsonb_build_array(
      case v_dir when 'in' then public.internal_line(public.internal_acc('cheques_receivable'), v_amount, 0, v_branch, 'شيك ' || v_no)
                 else public.internal_line(public.internal_acc('cheques_payable'), 0, v_amount, v_branch, 'شيك ' || v_no) end,
      v_party_line));

  -- الشيك يُنقص مديونية الطرف، فيُخصم من فواتيره من الأقدم للأحدث
  if v_party = 'customer' then
    perform public.internal_allocate_customer(v_cust, v_amount, 'cheques', v_id);
  elsif v_party = 'supplier' then
    perform public.internal_allocate_supplier(v_sup, v_amount, 'cheques', v_id);
  end if;
  return v_id;
end $function$;
