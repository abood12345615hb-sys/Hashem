-- ============================================================================
-- patch 34: اسم المحل / المستلم (نص حر) على الشيكات
-- يتيح كتابة اسم المحل أو المستلم أو أي بيان عند تسجيل شيك وارد/صادر، ويظهر في الشيكات وتقرير الشيكات.
-- ============================================================================
alter table public.cheques add column if not exists payee_name text;

create or replace function public.fn_register_cheque(p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_dir text := p ->> 'direction'; v_party text := p ->> 'party_type';
  v_branch uuid := nullif(p ->> 'branch_id', '')::uuid;
  v_amount numeric := round(coalesce((p ->> 'amount')::numeric, 0), 2);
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
  return v_id;
end $$;
