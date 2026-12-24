-- ═════════════════════════════════════════════════════════════════════════
-- patch 52: حذف المكرر وغير المستخدم (تقرير الفحص 2026-12-24)
--  1) 13 فهرساً يغطي كلاً منها فهرس آخر يبدأ بالأعمدة نفسها: تزيد عمل الحفظ دون فائدة في القراءة
--  2) 3 دوال لا يستدعيها النظام في أي إصدار
--  لا يمس أي بيانات.
-- ═════════════════════════════════════════════════════════════════════════
drop index if exists public.idx_role_perms_role;               -- role_permissions_pkey (role_id, permission_id)
drop index if exists public.idx_purchase_items_invoice;        -- idx_pur_items_invoice (invoice_id, product_id)
drop index if exists public.idx_count_items_count;             -- stock_count_items_count_id_product_id_key
drop index if exists public.idx_request_items_req;             -- stock_request_items_request_id_product_id_key
drop index if exists public.idx_je_date;                       -- idx_je_date_id (entry_date, id)
drop index if exists public.idx_asset_dep_asset;               -- asset_depreciation_asset_id_period_key
drop index if exists public.idx_budget_lines_budget;           -- uq_budget_line (budget_id, ...)
drop index if exists public.idx_commissions_period;            -- commissions_period_id_employee_id_key
drop index if exists public.idx_sales_returns_date;            -- sales_returns_date_branch_idx (return_date, branch_id)
drop index if exists public.idx_payrolls_period;               -- payrolls_period_id_employee_id_key
drop index if exists public.idx_rates_lookup;                  -- exchange_rates_currency_code_rate_date_key
drop index if exists public.idx_po_items_po;                   -- purchase_order_items_po_id_product_id_key
drop index if exists public.backup_restore_chunks_session_idx; -- backup_restore_chunks_session_tbl_seq_key

drop function if exists public.fn_touch_login();                          -- fn_register_session يحدّث آخر دخول
drop function if exists public.internal_sales_cost_totals();              -- حلّت محلها internal_sales_cost_totals_since
drop function if exists public.fn_set_pos_discount(boolean, numeric);     -- حلّت محلها fn_set_pos_discount_mode
