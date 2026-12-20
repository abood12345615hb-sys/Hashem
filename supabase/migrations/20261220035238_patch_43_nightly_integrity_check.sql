-- Patch 43 — فحص سلامة الحسابات (يدوي + ليلي تلقائي)
create table if not exists public.integrity_runs (
  id uuid primary key default gen_random_uuid(),
  ran_at timestamptz not null default now(),
  failed_count int not null default 0,
  report jsonb not null default '[]'::jsonb
);
alter table public.integrity_runs enable row level security;
drop policy if exists sel on public.integrity_runs;
create policy sel on public.integrity_runs for select to authenticated
  using ((select public.has_permission('accounting','view')));

create or replace function public.fn_integrity_check()
returns table(code text, label text, ok boolean, diff numeric, detail text)
language plpgsql stable security definer set search_path = public as $function$
declare v_acc_recv uuid; v_acc_pay uuid; v_acc_inv uuid;
begin
  select account_id into v_acc_recv from public.account_mappings where key = 'receivables';
  select account_id into v_acc_pay  from public.account_mappings where key = 'payables';
  select account_id into v_acc_inv  from public.account_mappings where key = 'inventory';

  -- 1) توازن كل قيد على حدة
  return query
  select 'unbalanced_entries', 'قيود غير متوازنة', count(*) = 0, coalesce(max(abs(d - c)), 0),
         coalesce(string_agg(entry_no, ', ' order by entry_no), '')
    from (select je.entry_no, sum(jl.debit) d, sum(jl.credit) c
            from public.journal_entries je join public.journal_lines jl on jl.entry_id = je.id
           where je.status = 'posted'
           group by je.id, je.entry_no
          having abs(sum(jl.debit) - sum(jl.credit)) > 0.0005) t;

  -- 2) ميزان المراجعة
  return query
  select 'trial_balance', 'ميزان المراجعة', abs(coalesce(sum(jl.debit - jl.credit), 0)) <= 0.0005,
         round(coalesce(sum(jl.debit - jl.credit), 0), 3), ''
    from public.journal_lines jl join public.journal_entries je on je.id = jl.entry_id
   where je.status = 'posted';

  -- 3) مستندات بلا قيد
  return query
  select 'missing_je', 'مستندات بلا قيد محاسبي', count(*) = 0, count(*)::numeric,
         coalesce(string_agg(src || ':' || doc, ', ' order by src, doc), '')
    from (
      select 'sales_invoices' src, i.invoice_no doc from public.sales_invoices i
       where i.status <> 'cancelled' and not exists (
         select 1 from public.journal_entries je where je.source_type = 'sales_invoices' and je.source_id = i.id::text and je.status = 'posted')
      union all
      select 'purchase_invoices', i.invoice_no from public.purchase_invoices i
       where i.status = 'posted' and not exists (
         select 1 from public.journal_entries je where je.source_type = 'purchase_invoices' and je.source_id = i.id::text and je.status = 'posted')
      union all
      select 'sales_returns', r.return_no from public.sales_returns r
       where r.status = 'posted' and not exists (
         select 1 from public.journal_entries je where je.source_type = 'sales_returns' and je.source_id = r.id::text and je.status = 'posted')
      union all
      select 'purchase_returns', r.return_no from public.purchase_returns r
       where r.status = 'posted' and not exists (
         select 1 from public.journal_entries je where je.source_type = 'purchase_returns' and je.source_id = r.id::text and je.status = 'posted')
    ) t;

  -- 4) قيود مكرَّرة لنفس المستند
  return query
  select 'duplicate_je', 'قيود مكرَّرة لنفس المستند', count(*) = 0, count(*)::numeric,
         coalesce(string_agg(source_type || ':' || source_id, ', '), '')
    from (select je.source_type, je.source_id
            from public.journal_entries je
           where je.status = 'posted' and je.reversal_of is null and je.source_id is not null
           group by je.source_type, je.source_id, je.source_event
          having count(*) > 1) t;

  -- 5) حساب الفاتورة داخلياً: الصافي + الضريبة − الخصم = الإجمالي
  return query
  select 'invoice_math', 'حساب إجمالي فواتير البيع', count(*) = 0, coalesce(max(abs(g)), 0),
         coalesce(string_agg(invoice_no, ', ' order by invoice_no), '')
    from (select i.invoice_no, coalesce(i.subtotal,0) + coalesce(i.tax_amount,0) - coalesce(i.discount,0) - coalesce(i.total,0) g
            from public.sales_invoices i where i.status <> 'cancelled') t
   where abs(g) > 0.005;

  -- 6) المدفوع + المتبقي = الإجمالي في فواتير البيع
  return query
  select 'invoice_settlement', 'المدفوع والمتبقي في فواتير البيع', count(*) = 0, coalesce(max(abs(g)), 0),
         coalesce(string_agg(invoice_no, ', ' order by invoice_no), '')
    from (select i.invoice_no, coalesce(i.paid_amount,0) - coalesce(i.change_amount,0) + coalesce(i.remaining,0) - coalesce(i.total,0) g
            from public.sales_invoices i where i.status <> 'cancelled') t
   where abs(g) > 0.005;

  -- 7) المرتجعات لا تتجاوز صافي الفاتورة
  return query
  select 'returns_cap', 'مرتجعات تتجاوز صافي الفاتورة', count(*) = 0, coalesce(max(g), 0),
         coalesce(string_agg(invoice_no, ', ' order by invoice_no), '')
    from (select i.invoice_no,
                 coalesce((select sum(r.refund_amount) from public.sales_returns r where r.invoice_id = i.id and r.status='posted'),0)
               + coalesce((select sum(e.returned_total) from public.exchanges e where e.original_invoice_id = i.id and e.status='posted'),0)
               - greatest(coalesce(i.total,0), 0) g
            from public.sales_invoices i where i.status <> 'cancelled') t
   where g > 0.005;

  -- 8) المدفوع + المتبقي + المرتجع = الإجمالي في فواتير الشراء
  return query
  select 'purchase_settlement', 'المدفوع والمتبقي في فواتير الشراء', count(*) = 0, coalesce(max(abs(g)), 0),
         coalesce(string_agg(invoice_no, ', ' order by invoice_no), '')
    from (select i.invoice_no,
                 coalesce(i.paid_amount,0) + coalesce(i.remaining,0)
               + coalesce((select sum(r.total) from public.purchase_returns r where r.invoice_id = i.id and r.status='posted'),0)
               - coalesce(i.total,0) g
            from public.purchase_invoices i where i.status = 'posted') t
   where abs(g) > 0.005;

  -- 9) أرصدة المخزون = مجموع الحركات
  return query
  select 'stock_vs_movements', 'أرصدة المخزون مقابل الحركات', count(*) = 0, coalesce(max(abs(g)), 0), count(*)::text || ' صنف/مخزن'
    from (select sb.branch_id, sb.product_id,
                 coalesce(sb.qty_on_hand,0) - coalesce((select sum(coalesce(m.qty_in,0) - coalesce(m.qty_out,0))
                                                          from public.stock_movements m
                                                         where m.branch_id = sb.branch_id and m.product_id = sb.product_id), 0) g
            from public.stock_balances sb) t
   where abs(g) > 0.0005;

  -- 10) أرصدة المخزون = مجموع الطبقات
  return query
  select 'stock_vs_layers', 'أرصدة المخزون مقابل الطبقات', count(*) = 0, coalesce(max(abs(g)), 0), count(*)::text || ' صنف/مخزن'
    from (select sb.branch_id, sb.product_id,
                 coalesce(sb.qty_on_hand,0) - coalesce((select sum(coalesce(l.qty_on_hand,0))
                                                          from public.stock_layers l
                                                         where l.branch_id = sb.branch_id and l.product_id = sb.product_id), 0) g
            from public.stock_balances sb) t
   where abs(g) > 0.0005;

  -- 11) كميات سالبة
  return query
  select 'negative_stock', 'كميات مخزون سالبة', count(*) = 0, coalesce(min(qty_on_hand), 0), count(*)::text || ' صنف/مخزن'
    from public.stock_balances where coalesce(qty_on_hand, 0) < 0;

  -- 12) رصيد العملاء في الدفاتر مقابل متبقي الفواتير
  return query
  select 'receivables_vs_invoices', 'ذمم العملاء: الدفاتر مقابل الفواتير',
         abs(coalesce(gl, 0) - coalesce(inv, 0)) <= 0.005, round(coalesce(gl, 0) - coalesce(inv, 0), 3), ''
    from (select (select coalesce(sum(jl.debit - jl.credit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.status = 'posted' and jl.account_id = v_acc_recv) gl,
                 (select coalesce(sum(i.remaining), 0) from public.sales_invoices i where i.status <> 'cancelled') inv) t;

  -- 13) رصيد الموردين في الدفاتر مقابل متبقي الفواتير
  return query
  select 'payables_vs_invoices', 'ذمم الموردين: الدفاتر مقابل الفواتير',
         abs(coalesce(gl, 0) - coalesce(inv, 0)) <= 0.005, round(coalesce(gl, 0) - coalesce(inv, 0), 3), ''
    from (select (select coalesce(sum(jl.credit - jl.debit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.status = 'posted' and jl.account_id = v_acc_pay) gl,
                 (select coalesce(sum(i.remaining), 0) from public.purchase_invoices i where i.status = 'posted') inv) t;

  -- 14) الصندوق والبنوك: الدفاتر مقابل حركات الصندوق
  return query
  select 'cash_vs_movements', 'الصندوق والبنوك: الدفاتر مقابل الحركات',
         abs(coalesce(gl, 0) - coalesce(mv, 0)) <= 0.005, round(coalesce(gl, 0) - coalesce(mv, 0), 3), ''
    from (select (select coalesce(sum(jl.debit - jl.credit), 0) from public.journal_lines jl
                   join public.journal_entries je on je.id = jl.entry_id
                  where je.status = 'posted'
                    and jl.account_id in (select account_id from public.payment_methods where account_id is not null)) gl,
                 (select coalesce(sum(case when ct.direction = 'in' then ct.amount else -ct.amount end), 0)
                    from public.cash_transactions ct) mv) t;
end $function$;

-- يشغّل الفحص، يحفظ النتيجة، ويُشعر مدير النظام عند أي فرق
create or replace function public.fn_integrity_check_run()
returns jsonb language plpgsql security definer set search_path = public as $function$
declare v_rows jsonb; v_bad jsonb; v_n int; v_role uuid; v_run uuid; v_body text;
begin
  select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) into v_rows from public.fn_integrity_check() t;
  select coalesce(jsonb_agg(e), '[]'::jsonb) into v_bad
    from jsonb_array_elements(v_rows) e where (e ->> 'ok')::boolean is not true;
  v_n := jsonb_array_length(v_bad);

  insert into public.integrity_runs (failed_count, report) values (v_n, v_rows) returning id into v_run;

  if v_n > 0 then
    select id into v_role from public.roles where code = 'super_admin';
    select string_agg('• ' || (e ->> 'label') || ': ' || coalesce(nullif(e ->> 'diff', ''), '') ||
                      coalesce(' — ' || nullif(e ->> 'detail', ''), ''), E'\n')
      into v_body from jsonb_array_elements(v_bad) e;
    insert into public.notifications (role_id, type, title, body, ref_table, ref_id, priority)
    values (v_role, 'integrity', 'فحص سلامة الحسابات: ' || v_n || ' فرق',
            left(coalesce(v_body, ''), 1500), 'integrity_runs', v_run, 'high');
  end if;

  return jsonb_build_object('run_id', v_run, 'failed', v_n, 'report', v_rows);
end $function$;

revoke all on function public.fn_integrity_check() from public, anon, authenticated;
revoke all on function public.fn_integrity_check_run() from public, anon, authenticated;
grant execute on function public.fn_integrity_check() to authenticated;
grant execute on function public.fn_integrity_check_run() to authenticated;
