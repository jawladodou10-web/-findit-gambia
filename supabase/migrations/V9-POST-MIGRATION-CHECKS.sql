-- Run after 202612160004_commerce_billing_admin.sql.
select table_name from information_schema.tables
where table_schema='public' and table_name in
('staff_roles','audit_events','billing_plans','billing_subscriptions','billing_payments','invoices','refund_requests','commission_entries','ad_campaigns','order_status_events','conversation_read_state')
order by table_name;

select c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in
('staff_roles','audit_events','billing_plans','billing_subscriptions','billing_payments','invoices','refund_requests','commission_entries','ad_campaigns','order_status_events','conversation_read_state')
order by c.relname;

-- Expected: no rows. Existing V8 tables should still be present.
select expected.table_name from (values
 ('profiles'),('companies'),('products'),('product_images'),('rfqs'),('quotes'),('orders'),('conversations'),('messages')
) as expected(table_name)
where not exists(select 1 from information_schema.tables t where t.table_schema='public' and t.table_name=expected.table_name);

-- Review privileged staff assignments. Expected: empty until owner provisions staff.
select user_id,staff_role,permissions,granted_by,created_at from public.staff_roles order by created_at;
