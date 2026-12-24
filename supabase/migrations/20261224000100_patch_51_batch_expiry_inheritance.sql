-- ═════════════════════════════════════════════════════════════════════════
-- patch 51: تواريخ الدفعات عند استلام التحويل ومرتجع البيع والاستبدال
--  1) التحويل: كان كل سطر استلام يبدأ من أقرب دفعة انتهاءً دون خصم ما سجّله سطر سابق من التحويل نفسه.
--     الآن: المتبقي لكل دفعة = المرسل منها - المسجّل منها في الوجهة، مع تقديم الدفعة التي خرجت بسعر السطر نفسه.
--  2) مرتجع البيع: كان المرتجع الثاني من الفاتورة نفسها يعود إلى الدفعة نفسها مرة أخرى.
--     الآن: تُخصم المرتجعات السابقة، ويُعاد إلى الأقرب انتهاءً أولاً.
--  3) الاستبدال: كانت البضاعة الراجعة به تدخل المخزون دون أن تعود إلى دفعتها. الآن تُعامل كمرتجع البيع.
--  لا يغيّر الكميات أو التكلفة أو القيود، ولا يعدّل أي بيانات سابقة.
-- ═════════════════════════════════════════════════════════════════════════
create or replace function public.trg_stock_movement_batches() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_rem numeric; b record; v_take numeric; m record; v_inv uuid;
begin
  if new.qty_out > 0 then
    if not exists (select 1 from public.product_batches where branch_id = new.branch_id and product_id = new.product_id and qty_remaining > 0) then
      return null;
    end if;
    v_rem := new.qty_out;
    for b in select id, qty_remaining from public.product_batches
              where branch_id = new.branch_id and product_id = new.product_id and qty_remaining > 0
              order by expiry_date nulls last, received_at for update
    loop
      exit when v_rem <= 0;
      v_take := least(v_rem, b.qty_remaining);
      update public.product_batches set qty_remaining = qty_remaining - v_take where id = b.id;
      insert into public.batch_moves (batch_id, movement_id, qty) values (b.id, new.id, -v_take);
      v_rem := v_rem - v_take;
    end loop;

  elsif new.qty_in > 0 and new.movement_type = 'transfer_in' then
    -- الوجهة ترث دفعات المصدر لنفس التحويل، وكل دفعة بقدر ما أُرسل منها فقط
    v_rem := new.qty_in;
    for m in select s.batch_no, s.expiry_date,
                    s.sent - coalesce((select sum(d.qty_received) from public.product_batches d
                                        where d.source_type = new.ref_type and d.source_id = new.ref_id
                                          and d.branch_id = new.branch_id and d.product_id = new.product_id
                                          and d.batch_no is not distinct from s.batch_no
                                          and d.expiry_date is not distinct from s.expiry_date), 0) as q
               from (select pb.batch_no, pb.expiry_date, sum(-bm.qty) as sent,
                            bool_or(sl.purchase_price is not distinct from new.lot_price) as same_price
                       from public.batch_moves bm
                       join public.product_batches pb on pb.id = bm.batch_id
                       join public.stock_movements sm on sm.id = bm.movement_id
                       left join public.stock_layers sl on sl.id = sm.layer_id
                      where sm.ref_type = new.ref_type and sm.ref_id = new.ref_id and sm.movement_type = 'transfer_out'
                        and sm.product_id = new.product_id and bm.qty < 0
                      group by pb.batch_no, pb.expiry_date) s
              order by s.same_price desc, s.expiry_date nulls last, s.batch_no
    loop
      exit when v_rem <= 0;
      v_take := least(v_rem, m.q);
      continue when v_take <= 0;
      insert into public.product_batches (branch_id, product_id, batch_no, expiry_date, qty_received, qty_remaining, movement_id, source_type, source_id)
      values (new.branch_id, new.product_id, m.batch_no, m.expiry_date, v_take, v_take, new.id, new.ref_type, new.ref_id);
      v_rem := v_rem - v_take;
    end loop;

  elsif new.qty_in > 0 and new.movement_type in ('sale_return', 'exchange_in') then
    -- الراجع يعود لنفس الدفعات التي صُرف منها، بعد خصم مرتجعات الفاتورة واستبدالاتها السابقة
    if new.movement_type = 'sale_return' then
      select invoice_id into v_inv from public.sales_returns where id = new.ref_id;
    else
      select original_invoice_id into v_inv from public.exchanges where id = new.ref_id;
    end if;
    v_rem := new.qty_in;
    for m in select bm.batch_id, -sum(bm.qty) as q
               from public.batch_moves bm
               join public.stock_movements sm on sm.id = bm.movement_id
               join public.product_batches pb on pb.id = bm.batch_id
              where sm.product_id = new.product_id and sm.branch_id = new.branch_id
                and ((sm.ref_type = 'sales_invoices' and sm.ref_id = v_inv)
                  or (sm.movement_type = 'sale_return'
                      and sm.ref_id in (select r.id from public.sales_returns r where r.invoice_id = v_inv))
                  or (sm.movement_type = 'exchange_in'
                      and sm.ref_id in (select x.id from public.exchanges x where x.original_invoice_id = v_inv)))
              group by bm.batch_id, pb.expiry_date
             having -sum(bm.qty) > 0
              order by pb.expiry_date nulls last, bm.batch_id
    loop
      exit when v_rem <= 0;
      v_take := least(v_rem, m.q);
      update public.product_batches set qty_remaining = qty_remaining + v_take where id = m.batch_id;
      insert into public.batch_moves (batch_id, movement_id, qty) values (m.batch_id, new.id, v_take);
      v_rem := v_rem - v_take;
    end loop;
  end if;
  return null;
end $$;
