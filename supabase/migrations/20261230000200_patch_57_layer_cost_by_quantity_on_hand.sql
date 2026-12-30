-- patch 57 — قيمة المخزون: متوسط تكلفة الدفعة عند إضافة كمية إليها يُحسب على الكمية الموجودة منها الآن
-- كان يُحسب على كل ما دخل الدفعة منذ البداية (ومنه ما بيع)، فتبتعد قيمة المخزون قليلاً عن الدفاتر.
-- لا يغيّر أي دفعة أو قيد سابق.
do $outer$
declare d text; a text := '(unit_cost * qty_received + p_mv.unit_cost * p_mv.qty_in) / (qty_received + p_mv.qty_in)';
  b text := '(unit_cost * qty_on_hand + p_mv.unit_cost * p_mv.qty_in) / (qty_on_hand + p_mv.qty_in)';
begin
  select pg_get_functiondef('public.internal_apply_layers'::regproc) into strict d;
  if position(b in d) > 0 then return; end if;
  if length(d) - length(replace(d, a, '')) <> length(a) then raise exception 'patch57: not matched'; end if;
  d := replace(replace(d, a, b), 'p_mv.unit_cost > 0 and (qty_received + p_mv.qty_in) > 0', 'p_mv.unit_cost > 0 and (qty_on_hand + p_mv.qty_in) > 0');
  execute d;
end $outer$;
