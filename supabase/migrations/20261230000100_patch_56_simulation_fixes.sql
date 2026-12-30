-- ═════════════════════════════════════════════════════════════════════════
-- patch 56 — إصلاحات اختبار الشركة التجريبية (30/12/2026)
--  1) has_permission كانت تُرجع NULL بدل false، فلا توقف حواجز الدوال «if not has_permission(...)»
--  2) الفحص الليلي: أولوية الإشعار، وتنبيهات خاطئة  3) استبدال الفاتورة الآجلة  4) البيع أثناء الجرد
--  5) ارتداد الشيك  6) صافي الصندوق  7، 8) العمولات  9) فوترة أمر البيع مرتين  10) الفترة المقفلة
--  11) دفعة مرتجع الشراء  12) تكلفة التالف والهدايا والجرد  13) إلغاء تحويل لم يُصرف
--  لا يغيّر أي فاتورة أو قيد أو رصيد سابق.
-- ═════════════════════════════════════════════════════════════════════════

-- 1) الصلاحيات ─────────────────────────────────────────────────────────────
create or replace function public.has_permission(p_module text, p_action text) returns boolean
language sql stable security definer set search_path = public as $$
  -- لا تُرجع NULL أبداً: «not NULL» لا يُوقف شيئاً. الحذف لمدير النظام فقط (يتجاوز كل الاستثناءات)
  select coalesce((p_action <> 'delete' or public.is_super_admin()) and public.internal_device_ok() and (public.is_super_admin() or (
    exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_active)
    and not exists (
      select 1 from public.user_permissions up join public.permissions pm on pm.id = up.permission_id
       where up.user_id = auth.uid() and up.effect = 'deny' and pm.module = p_module and pm.action = p_action)
    and (exists (
      select 1 from public.profiles p
        join public.role_permissions rp on rp.role_id = p.role_id
        join public.permissions pm on pm.id = rp.permission_id
       where p.id = auth.uid() and pm.module = p_module and pm.action = p_action)
      or exists (
      select 1 from public.user_permissions up join public.permissions pm on pm.id = up.permission_id
       where up.user_id = auth.uid() and up.effect = 'grant' and pm.module = p_module and pm.action = p_action)))), false)
$$;

-- نفس الثغرة لحساب موقوف (بلا فرع في هذه الدالة): «p_branch = NULL» تُرجع NULL
create or replace function public.can_access_branch(p_branch uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(p_branch is not null and (
    public.sees_all_branches()
    or p_branch = public.auth_branch_id()
    or exists (select 1 from public.branches k
               where k.id = p_branch and k.is_kiosk and k.parent_branch_id = public.auth_branch_id())), false)
$$;
create or replace function public.can_access_pos_branch(p_branch uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(p_branch is not null and (
    public.is_super_admin()
    or p_branch = public.auth_branch_id()
    or exists (select 1 from public.branches k
               where k.id = p_branch and k.is_kiosk and k.parent_branch_id = public.auth_branch_id())), false)
$$;

-- مدير المخزون يبيع من نقطة البيع، فيحتاج فتح وردية
insert into public.role_permissions (role_id, permission_id)
select r.id, p.id from public.roles r, public.permissions p
 where r.code = 'warehouse_manager' and p.module = 'shifts' and p.action = 'create'
on conflict do nothing;

-- أعمدة ─────────────────────────────────────────────────────────────────────
alter table public.exchanges add column if not exists credit_amount numeric(15,3) not null default 0;
comment on column public.exchanges.credit_amount is 'الجزء من فرق الاستبدال الذي خُصم من دين العميل بدل صرفه نقداً';
alter table public.commissions add column if not exists paid_in_expenses numeric(15,3) not null default 0;
comment on column public.commissions.paid_in_expenses is 'عمولات صُرفت للموظف من شاشة المصروفات خلال الشهر، لا تُصرف مرة ثانية مع الراتب';
alter type public.transfer_status add value if not exists 'cancelled';

-- 5) إلغاء توزيع مبلغ على الفواتير (شيك مرتد أو ملغى): يعود المتبقي كما كان
create or replace function public.internal_deallocate(p_src_table text, p_src_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare r record; v_bypass text := coalesce(current_setting('app.sod_bypass', true), '');
begin
  perform set_config('app.sod_bypass', 'on', true);
  for r in delete from public.payment_allocations where source_table = p_src_table and source_id = p_src_id returning doc_table, doc_id, amount loop
    if r.doc_table = 'sales_invoices' then
      update public.sales_invoices set paid_amount = paid_amount - r.amount, remaining = remaining + r.amount where id = r.doc_id;
    elsif r.doc_table = 'purchase_invoices' then
      update public.purchase_invoices
         set paid_amount = paid_amount - r.amount, remaining = remaining + r.amount,
             payment_status = (case when paid_amount - r.amount > 0.0005 then 'partial' else 'unpaid' end)::public.pay_status
       where id = r.doc_id;
    end if;
  end loop;
  perform set_config('app.sod_bypass', v_bypass, true);
end $$;
revoke all on function public.internal_deallocate(text, uuid) from public, anon, authenticated;

-- 4) الجرد: كمية النظام تُؤخذ لحظة إدخال العد، فلا يؤثر ما يُباع أو يُحوَّل بعده على الفرق
create or replace function public.trg_count_item_system_qty() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.actual_qty is not null and new.actual_qty is distinct from old.actual_qty then
    new.system_qty := coalesce((select b.qty_on_hand from public.stock_counts c
                                  join public.stock_balances b on b.branch_id = c.branch_id and b.product_id = new.product_id
                                 where c.id = new.count_id), 0);
  end if;
  return new;
end $$;
revoke all on function public.trg_count_item_system_qty() from public, anon, authenticated;
drop trigger if exists a_system_qty on public.stock_count_items;
create trigger a_system_qty before update of actual_qty on public.stock_count_items
  for each row execute function public.trg_count_item_system_qty();

create or replace function public.fn_approve_stock_count(p_count uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  c public.stock_counts%rowtype; i public.stock_count_items%rowtype;
  v_cost numeric; v_net_value numeric := 0; v_n int := 0; v_sys numeric; v_diff numeric;
begin
  if not public.has_permission('stock_counts','approve') then raise exception 'FORBIDDEN'; end if;
  select * into c from public.stock_counts where id = p_count for update;
  if not found then raise exception 'COUNT_NOT_FOUND'; end if;
  if c.status <> 'in_progress' then raise exception 'INVALID_STATUS: %', c.status; end if;
  if not public.can_access_branch(c.branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if exists (select 1 from public.stock_count_items where count_id = c.id and actual_qty is null) then
    raise exception 'COUNT_INCOMPLETE';
  end if;

  for i in select * from public.stock_count_items where count_id = c.id order by product_id loop
    v_diff := i.actual_qty - i.system_qty;  -- فرق لحظة العد، يُضاف إلى الرصيد الحالي
    v_cost := 0;
    if v_diff <> 0 then
      select qty_on_hand, avg_cost into v_sys, v_cost from public.stock_balances
       where branch_id = c.branch_id and product_id = i.product_id for update;
      v_cost := coalesce(v_cost, 0);
      if v_diff > 0 then
        insert into public.stock_movements (branch_id, product_id, movement_type, qty_in, unit_cost, ref_type, ref_id, note)
        values (c.branch_id, i.product_id, 'count_adjustment', v_diff, v_cost, 'stock_counts', c.id, i.reason);
      else
        if coalesce(v_sys, 0) + v_diff < 0 then
          raise exception 'COUNT_OUTDATED: %', (select name from public.products where id = i.product_id);
        end if;
        v_cost := public.internal_lot_cost(c.branch_id, i.product_id, -v_diff, v_cost);
        insert into public.stock_movements (branch_id, product_id, movement_type, qty_out, unit_cost, ref_type, ref_id, note)
        values (c.branch_id, i.product_id, 'count_adjustment', -v_diff, v_cost, 'stock_counts', c.id, i.reason);
      end if;
      v_n := v_n + 1;
    end if;
    update public.stock_count_items set diff_value = round(v_diff * v_cost, 3) where id = i.id;
    v_net_value := v_net_value + v_diff * v_cost;
  end loop;

  update public.stock_counts set status = 'approved', approved_by = auth.uid(), approved_at = now() where id = c.id;
  return jsonb_build_object('count_id', c.id, 'adjusted_items', v_n, 'net_diff_value', round(v_net_value, 3));
end $$;

-- 12) التالف: بتكلفة الدفعات التي تخرج فعلاً، لا بمتوسط التكلفة
create or replace function public.trg_damaged_cost() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_avg numeric;
begin
  if new.unit_cost = 0 then
    select avg_cost into v_avg from public.stock_balances where branch_id = new.branch_id and product_id = new.product_id;
    new.unit_cost := case when new.source_type = 'manual' then public.internal_lot_cost(new.branch_id, new.product_id, new.qty, coalesce(v_avg, 0))
                          else coalesce(v_avg, 0) end;
  end if;
  return new;
end $$;
create or replace function public.trg_damaged_apply() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.source_type = 'manual' then
    insert into public.stock_movements (branch_id, product_id, movement_type, qty_out, unit_cost, ref_type, ref_id, note)
    values (new.branch_id, new.product_id, 'damage', new.qty, new.unit_cost, 'damaged_items', new.id, new.reason);
  end if;
  return new;
end $$;

-- 13) إلغاء تحويل لم يُصرف بعد: تُفك الكميات المحجوزة
create or replace function public.fn_cancel_transfer(p_transfer uuid) returns void
language plpgsql security definer set search_path = public as $$
declare t public.stock_transfers%rowtype; i record;
begin
  if not (public.has_permission('transfers','cancel') or public.has_permission('transfers','approve')) then raise exception 'FORBIDDEN'; end if;
  select * into t from public.stock_transfers where id = p_transfer for update;
  if not found then raise exception 'TRANSFER_NOT_FOUND'; end if;
  if not public.can_access_branch(t.from_branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if t.status::text <> 'created' then raise exception 'INVALID_STATUS: %', t.status; end if;
  for i in select product_id, layer_id, sum(qty_sent) as q from public.stock_transfer_items where transfer_id = t.id group by 1, 2 order by 1 loop
    if i.layer_id is not null then
      update public.stock_layers set qty_reserved = greatest(qty_reserved - i.q, 0) where id = i.layer_id;
    end if;
    update public.stock_balances set qty_reserved = greatest(qty_reserved - i.q, 0), updated_at = now()
     where branch_id = t.from_branch_id and product_id = i.product_id;
  end loop;
  update public.stock_transfers set status = 'cancelled' where id = t.id;
end $$;
revoke all on function public.fn_cancel_transfer(uuid) from public, anon;
grant execute on function public.fn_cancel_transfer(uuid) to authenticated, service_role;

-- تعديلات داخل دوال قائمة ───────────────────────────────────────────────────
do $outer$
declare r record; d text;
begin
  for r in select * from (values
    -- 2) الفحص الليلي
    (10, 'fn_integrity_check_run', $a$'integrity_runs', v_run, 'high')$a$, $b$'integrity_runs', v_run, 'important')$b$),
    (11, 'fn_integrity_check', $a$coalesce(i.paid_amount,0) - coalesce(i.change_amount,0) + coalesce(i.remaining,0) - coalesce(i.total,0) g$a$,
      $b$coalesce(i.paid_amount,0) + coalesce(i.remaining,0) - coalesce(i.total,0)
               + coalesce((select sum(r.credit_amount) from public.sales_returns r where r.invoice_id = i.id and r.status = 'posted'), 0)
               + coalesce((select sum(e.credit_amount) from public.exchanges e where e.original_invoice_id = i.id and e.status = 'posted'), 0)
               + coalesce((select sum(n.total) from public.party_notes n where n.sales_invoice_id = i.id and n.status = 'posted'), 0) g$b$),
    (12, 'fn_integrity_check', $a$    from (select i.invoice_no,
                 coalesce(i.paid_amount,0) + coalesce(i.remaining,0)
               + coalesce((select sum(r.total) from public.purchase_returns r where r.invoice_id = i.id and r.status='posted'),0)
               - coalesce(i.total,0) g
            from public.purchase_invoices i where i.status = 'posted') t
   where abs(g) > 0.005;$a$,
      $b$    from (select i.invoice_no, i.remaining, x.ret,
                 coalesce(i.paid_amount,0) + coalesce(i.remaining,0) + x.ret
               + coalesce((select sum(n.total) from public.party_notes n where n.purchase_invoice_id = i.id and n.status = 'posted'), 0)
               - coalesce(i.total,0) g
            from public.purchase_invoices i
            cross join lateral (select coalesce(sum(r.total), 0) as ret from public.purchase_returns r where r.invoice_id = i.id and r.status = 'posted') x
           where i.status = 'posted') t
   where abs(g) > 0.005 and not (g > 0 and g <= ret + 0.005 and coalesce(remaining, 0) <= 0.0005);  -- مرتجع بعد السداد = رصيد لنا عند المورد$b$),
    (13, 'fn_integrity_check', $a$         abs(coalesce(gl, 0) - coalesce(inv, 0)) <= 0.005, round(coalesce(gl, 0) - coalesce(inv, 0), 3), ''
    from (select (select coalesce(sum(jl.debit - jl.credit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.status = 'posted' and jl.account_id = v_acc_recv) gl,$a$,
      $b$         abs(coalesce(gl, 0) - coalesce(inv, 0)) <= 0.005, round(coalesce(gl, 0) - coalesce(inv, 0), 3), ''
    from (select (select coalesce(sum(jl.debit - jl.credit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.source_type in ('sales_invoices', 'sales_returns', 'exchanges') and jl.account_id = v_acc_recv)
                 -- ما وُزّع على الفواتير فقط: الدفعات المقدمة والأرصدة الافتتاحية ليست فرقاً
               - (select coalesce(sum(a.amount), 0) from public.payment_allocations a where a.doc_table = 'sales_invoices')
               + (select coalesce(sum(cp.tax_amount), 0) from public.customer_payments cp)
               - (select coalesce(sum(n.total), 0) from public.party_notes n where n.sales_invoice_id is not null and n.status = 'posted') gl,$b$),
    (14, 'fn_integrity_check', $a$    from (select (select coalesce(sum(jl.credit - jl.debit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.status = 'posted' and jl.account_id = v_acc_pay) gl,$a$,
      $b$    from (select (select coalesce(sum(jl.credit - jl.debit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.source_type in ('purchase_invoices', 'purchase_returns') and jl.account_id = v_acc_pay)
               - (select coalesce(sum(a.amount), 0) from public.payment_allocations a where a.doc_table = 'purchase_invoices')
               - (select coalesce(sum(n.total), 0) from public.party_notes n where n.purchase_invoice_id is not null and n.status = 'posted')
                 -- مرتجع بعد السداد: رصيد لنا عند المورد
               + (select coalesce(sum(greatest(i.paid_amount + i.remaining - i.total
                                               + coalesce((select sum(r.total) from public.purchase_returns r where r.invoice_id = i.id and r.status = 'posted'), 0)
                                               + coalesce((select sum(n.total) from public.party_notes n where n.purchase_invoice_id = i.id and n.status = 'posted'), 0), 0)), 0)
                    from public.purchase_invoices i where i.status = 'posted') gl,$b$),
    (15, 'fn_integrity_check', $a$                  where je.status = 'posted'
                    and jl.account_id in (select account_id from public.payment_methods where account_id is not null)) gl,$a$,
      $b$                  where je.source_type is not null and je.source_type not in ('opening_entry', 'recurring_entries', 'fx_revaluations')  -- القيود اليدوية لا حركة صندوق لها
                    and jl.account_id in (select account_id from public.payment_methods where account_id is not null)) gl,$b$),
    -- 3) الاستبدال: ما يستحقه العميل يُخصم من دينه أولاً
    (20, 'fn_post_exchange', $a$v_gtax numeric; v_eff numeric; v_ratesum numeric := 0;$a$, $b$v_gtax numeric; v_eff numeric; v_ratesum numeric := 0; v_credit numeric := 0;$b$),
    (21, 'fn_post_exchange', $a$  update public.exchanges set returned_total = v_ret_total, new_total = v_new_total, difference = v_diff where id = v_ex;$a$,
      $b$  if v_diff < 0 and v_inv.customer_id is not null and v_inv.remaining > 0 then
    v_credit := least(-v_diff, v_inv.remaining);
    update public.sales_invoices set remaining = remaining - v_credit where id = v_inv.id;
  end if;
  update public.exchanges set returned_total = v_ret_total, new_total = v_new_total, difference = v_diff, credit_amount = v_credit where id = v_ex;$b$),
    (22, 'fn_post_exchange', $a$  elsif v_diff < 0 then$a$, $b$  elsif v_diff + v_credit < 0 then$b$),
    (23, 'fn_post_exchange', $a$'refund', 'out', abs(v_diff), 'exchanges', v_ex);$a$, $b$'refund', 'out', abs(v_diff + v_credit), 'exchanges', v_ex);$b$),
    (24, 'fn_post_exchange', $a$'new_total', v_new_total, 'difference', v_diff);$a$, $b$'new_total', v_new_total, 'difference', v_diff, 'credit_amount', v_credit);$b$),
    (25, 'fn_post_exchange', $a$'exchange_out', v_qty, v_bal.avg_cost, 'exchanges', v_ex);$a$,
      $b$'exchange_out', v_qty, public.internal_lot_cost(v_inv.branch_id, v_prod.id, v_qty, v_bal.avg_cost), 'exchanges', v_ex);$b$),
    (26, 'internal_post_exchange', $a$greatest(v_diff, 0), greatest(-v_diff, 0), x.branch_id, 'تسوية فرق الاستبدال'),$a$,
      $b$greatest(v_diff, 0), greatest(-v_diff - x.credit_amount, 0), x.branch_id, 'تسوية فرق الاستبدال'),
    public.internal_line(public.internal_acc('receivables'), 0, x.credit_amount, x.branch_id, 'خصم فرق الاستبدال من الذمة', 'customer', x.customer_id),$b$),
    -- 5) الشيك المرتد أو الملغى يعيد المتبقي على فواتيره
    (30, 'fn_settle_cheque', $a$  end if;
  update public.cheques set status = p_status$a$, $b$    perform public.internal_deallocate('cheques', c.id);
  end if;
  update public.cheques set status = p_status$b$),
    (31, 'trg_sales_invoice_terms', $a$new.remaining > coalesce(old.remaining, 0) then$a$,
      $b$new.remaining > coalesce(old.remaining, 0)
     and new.subtotal is distinct from old.subtotal then  -- عند البيع فقط، لا عند عودة دين قديم (شيك مرتد)$b$),
    -- 6) صافي الصندوق يشمل التحصيل النقدي من الآجل والإيرادات الأخرى النقدية
    (40, 'fn_sales_expense_report', $a$0::numeric as cash_returns, 0::numeric as exchange_cash, 0::numeric as expenses, 0::numeric as deducted$a$,
      $b$0::numeric as cash_returns, 0::numeric as exchange_cash, 0::numeric as expenses, 0::numeric as deducted, 0::numeric as collections, 0::numeric as other_income$b$),
    (41, 'fn_sales_expense_report', $a$sr.refund_amount - coalesce(sr.credit_amount, 0), 0, 0, 0$a$, $b$sr.refund_amount - coalesce(sr.credit_amount, 0), 0, 0, 0, 0, 0$b$),
    (42, 'fn_sales_expense_report', $a$0, 0, 0, 0, x.difference, 0, 0$a$, $b$0, 0, 0, 0, x.difference + x.credit_amount, 0, 0, 0, 0$b$),
    (43, 'fn_sales_expense_report', $a$case when e.deduct_from_sales then e.amount else 0 end
      from public.expenses e
     where e.status = 'posted' and e.branch_id = any (v_ids) and e.expense_date between p_from and p_to$a$,
      $b$case when e.deduct_from_sales then e.amount else 0 end, 0, 0
      from public.expenses e
     where e.status = 'posted' and e.branch_id = any (v_ids) and e.expense_date between p_from and p_to
    union all
    select cp.branch_id, cp.paid_at, 0, 0, 0, 0, 0, 0, 0, cp.amount, 0
      from public.customer_payments cp join public.payment_methods pm on pm.id = cp.payment_method_id and pm.is_cash
     where cp.branch_id = any (v_ids) and cp.paid_at between p_from and p_to
    union all
    select oi.branch_id, oi.income_date, 0, 0, 0, 0, 0, 0, 0, 0, oi.amount
      from public.other_incomes oi join public.payment_methods pm on pm.id = oi.payment_method_id and pm.is_cash
     where oi.branch_id = any (v_ids) and oi.income_date between p_from and p_to$b$),
    (44, 'fn_sales_expense_report', $a$sum(expenses) as expenses, sum(deducted) as deducted$a$, $b$sum(expenses) as expenses, sum(deducted) as deducted,
           sum(collections) as collections, sum(other_income) as other_income$b$),
    (45, 'fn_sales_expense_report', $a$'net_box', g.cash_sales - g.cash_returns + g.exchange_cash - g.deducted)$a$,
      $b$'collections', g.collections, 'other_income', g.other_income,
           'net_box', g.cash_sales - g.cash_returns + g.exchange_cash + g.collections + g.other_income - g.deducted)$b$),
    -- 7، 8) العمولات: ما صُرف من المصروفات لا يُصرف مرة ثانية، والمرتجع يُخصم بلا ضريبته كما احتُسب البيع
    (50, 'fn_calculate_commissions', $a$select coalesce(sum(sr.refund_amount), 0) into v_ret$a$,
      $b$select round(coalesce(sum(sr.refund_amount * case when v_basis = 'total' or si.total <= 0 then 1 else (si.total - si.tax_amount) / si.total end), 0), 3) into v_ret$b$),
    (51, 'fn_calculate_commissions', $a$insert into public.commissions (employee_id, branch_id, period_id, total_sales, eligible_sales, rate, amount)
    values (e.id, e.branch_id, p_period, v_total, v_elig, e.commission_rate, round(v_elig * e.commission_rate / 100, 3))$a$,
      $b$insert into public.commissions (employee_id, branch_id, period_id, total_sales, eligible_sales, rate, amount, paid_in_expenses)
    values (e.id, e.branch_id, p_period, v_total, v_elig, e.commission_rate, round(v_elig * e.commission_rate / 100, 3),
            coalesce((select sum(x.amount) from public.expenses x join public.expense_categories k on k.id = x.category_id and k.kind = 'commission'
                       where x.beneficiary_employee_id = e.id and x.status = 'posted' and x.expense_date >= v_from and x.expense_date < v_to), 0))$b$),
    (52, 'fn_calculate_commissions', $a$rate = excluded.rate, amount = excluded.amount,$a$, $b$rate = excluded.rate, amount = excluded.amount, paid_in_expenses = excluded.paid_in_expenses,$b$),
    (53, 'fn_calculate_payroll', $a$select coalesce(sum(amount), 0) into v_comm from public.commissions$a$,
      $b$select coalesce(sum(greatest(amount - paid_in_expenses, 0)), 0) into v_comm from public.commissions$b$),
    -- 9) أمر البيع يُفوتر مرة واحدة
    (60, 'fn_create_sale', $a$  if v_offline is not null and (v_offline > now() + interval '5 minutes'$a$,
      $b$  if v_order is not null then
    perform 1 from public.sales_orders where id = v_order for update;
    if exists (select 1 from public.sales_orders where id = v_order and status in ('converted', 'cancelled')) then raise exception 'ORDER_ALREADY_INVOICED'; end if;
  end if;
  if v_offline is not null and (v_offline > now() + interval '5 minutes'$b$),
    -- 10) لا قيد داخل فترة مقفلة. البيع دون إنترنت الذي يصل بعد الإقفال يُقيَّد في أول يوم مفتوح
    (70, 'internal_post_je', $a$  insert into public.journal_entries (entry_date, branch_id, description, source_type, source_id, source_event)$a$,
      $b$  if p_source_type is distinct from 'fiscal_years' then perform public.internal_assert_open(coalesce(p_date, current_date)); end if;
  insert into public.journal_entries (entry_date, branch_id, description, source_type, source_id, source_event)$b$),
    (71, 'internal_reverse_je', $a$  insert into public.journal_entries (entry_date,$a$,
      $b$  if e.source_type is distinct from 'fiscal_years' then perform public.internal_assert_open(coalesce(p_date, current_date)); end if;
  insert into public.journal_entries (entry_date,$b$),
    (72, 'internal_post_sale', $a$v_paid numeric := 0; v_cogs numeric;$a$, $b$v_paid numeric := 0; v_cogs numeric; v_date date; v_lock date;$b$),
    (73, 'internal_post_sale', $a$'sale', i.invoice_date::date, i.branch_id,$a$, $b$'sale', v_date, i.branch_id,$b$),
    (74, 'internal_post_sale', $a$  perform public.internal_post_je('sales_invoices'$a$,
      $b$  v_date := i.invoice_date::date; v_lock := public.internal_lock_date();
  if v_date <= v_lock and (i.offline_created_at is not null or (i.invoice_date at time zone 'Asia/Muscat')::date > v_lock) then v_date := v_lock + 1; end if;
  perform public.internal_post_je('sales_invoices'$b$),
    -- 11) مرتجع الشراء يُخصم من دفعة فاتورته أولاً
    (80, 'trg_stock_movement_batches', $a$              order by expiry_date nulls last, received_at for update$a$,
      $b$              order by (new.movement_type = 'purchase_return' and source_type = 'purchase_invoices'
                        and source_id = (select pr.invoice_id from public.purchase_returns pr where pr.id = new.ref_id)) desc nulls last,
                       expiry_date nulls last, received_at for update$b$),
    -- 12) الهدية بتكلفة الدفعة التي تخرج فعلاً
    (90, 'fn_issue_gift', $a$  select avg_cost into v_cost from public.stock_balances where branch_id = v_branch and product_id = v_product;$a$,
      $b$  select avg_cost into v_cost from public.stock_balances where branch_id = v_branch and product_id = v_product;
  v_cost := public.internal_lot_cost(v_branch, v_product, v_qty, coalesce(v_cost, 0));$b$)
  ) v(n, fn, a, b) order by n
  loop
    select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = r.fn;
    continue when position(r.b in d) > 0;  -- طُبّق سابقاً
    if length(d) - length(replace(d, r.a, '')) <> length(r.a) then raise exception 'patch56: step % (%) not matched', r.n, r.fn; end if;
    execute replace(d, r.a, r.b);
  end loop;
end $outer$;

notify pgrst, 'reload schema';
