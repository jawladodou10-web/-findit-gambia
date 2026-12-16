-- FindIt Gambia V9 additive commerce, billing and staff-control foundation.
-- SAFE-UPGRADE POLICY: creates new objects only; does not drop, truncate, rename,
-- rewrite or replace existing marketplace tables or user data.
create extension if not exists pgcrypto;

-- Staff permissions are separate from public profile roles. No staff account is
-- created by this migration; an existing trusted owner must provision staff.
create table if not exists public.staff_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  staff_role text not null check (staff_role in ('owner','supervisor','moderator','finance','support')),
  permissions jsonb not null default '{}'::jsonb,
  granted_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.audit_events (
  id uuid primary key default gen_random_uuid(), actor_id uuid references auth.users(id),
  action text not null, entity_type text not null, entity_id text,
  details jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);
create index if not exists audit_events_created_idx on public.audit_events(created_at desc);

create or replace function public.findit_has_permission(permission_name text)
returns boolean language sql stable security definer set search_path=public,pg_temp as $$
  select exists(select 1 from public.staff_roles s where s.user_id=auth.uid()
    and (s.staff_role='owner' or coalesce((s.permissions->>permission_name)::boolean,false)
      or (s.staff_role='supervisor' and permission_name in ('view_admin','manage_users','manage_suppliers','moderate_products','manage_rfqs','manage_orders','manage_messages'))
      or (s.staff_role='finance' and permission_name in ('view_admin','manage_billing','manage_refunds','view_finance'))
      or (s.staff_role='moderator' and permission_name in ('view_admin','manage_suppliers','moderate_products','manage_rfqs'))
      or (s.staff_role='support' and permission_name in ('view_admin','manage_messages','manage_complaints'))));
$$;
revoke all on function public.findit_has_permission(text) from public;
grant execute on function public.findit_has_permission(text) to authenticated;

create table if not exists public.billing_plans (
 id uuid primary key default gen_random_uuid(), code text not null unique, name text not null,
 description text, amount_minor bigint not null default 0 check(amount_minor>=0), currency char(3) not null default 'GMD',
 interval_unit text not null default 'month' check(interval_unit in ('month','year','one_time')),
 product_limit integer, monthly_lead_limit integer, features jsonb not null default '{}'::jsonb,
 is_active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.billing_subscriptions (
 id uuid primary key default gen_random_uuid(), company_id uuid not null references public.companies(id) on delete restrict,
 plan_id uuid not null references public.billing_plans(id) on delete restrict,
 status text not null default 'pending_payment' check(status in ('pending_payment','trialing','active','past_due','grace','cancelled','expired')),
 provider text, provider_customer_ref text, provider_subscription_ref text,
 current_period_start timestamptz, current_period_end timestamptz, cancel_at_period_end boolean not null default false,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index if not exists billing_subscriptions_company_idx on public.billing_subscriptions(company_id,status);
create table if not exists public.billing_payments (
 id uuid primary key default gen_random_uuid(), company_id uuid references public.companies(id) on delete restrict,
 subscription_id uuid references public.billing_subscriptions(id) on delete restrict,
 purpose text not null check(purpose in ('subscription','advertising','featured_product','featured_supplier','commission','verification_service','assisted_sourcing','other')),
 amount_minor bigint not null check(amount_minor>=0), currency char(3) not null,
 status text not null default 'pending' check(status in ('pending','processing','succeeded','failed','refunded','partially_refunded','cancelled')),
 provider text, provider_reference text, idempotency_key text not null unique,
 metadata jsonb not null default '{}'::jsonb, paid_at timestamptz, created_at timestamptz not null default now()
);
create index if not exists billing_payments_company_idx on public.billing_payments(company_id,created_at desc);
create table if not exists public.invoices (
 id uuid primary key default gen_random_uuid(), invoice_number text not null unique,
 company_id uuid references public.companies(id) on delete restrict,
 customer_id uuid references auth.users(id) on delete restrict,
 payment_id uuid references public.billing_payments(id) on delete restrict,
 currency char(3) not null, subtotal_minor bigint not null check(subtotal_minor>=0), tax_minor bigint not null default 0 check(tax_minor>=0),
 total_minor bigint not null check(total_minor>=0), status text not null default 'issued' check(status in ('draft','issued','paid','void','overdue')),
 issued_at timestamptz not null default now(), due_at timestamptz, paid_at timestamptz, lines jsonb not null default '[]'::jsonb,
 created_at timestamptz not null default now()
);
create table if not exists public.refund_requests (
 id uuid primary key default gen_random_uuid(), payment_id uuid not null references public.billing_payments(id) on delete restrict,
 requested_by uuid not null references auth.users(id), amount_minor bigint not null check(amount_minor>0), reason text not null,
 status text not null default 'requested' check(status in ('requested','under_review','approved','rejected','processing','succeeded','failed')),
 reviewed_by uuid references auth.users(id), provider_refund_ref text, decision_note text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.commission_entries (
 id uuid primary key default gen_random_uuid(), order_id uuid,
 company_id uuid references public.companies(id) on delete restrict,
 gross_minor bigint not null check(gross_minor>=0), commission_minor bigint not null check(commission_minor>=0),
 currency char(3) not null, rate_basis_points integer not null check(rate_basis_points between 0 and 10000),
 status text not null default 'accrued' check(status in ('accrued','payable','paid','reversed','waived')),
 calculation jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);
create table if not exists public.ad_campaigns (
 id uuid primary key default gen_random_uuid(), company_id uuid not null references public.companies(id) on delete restrict,
 campaign_type text not null check(campaign_type in ('homepage','sector','search','featured_supplier','featured_product')),
 title text not null, target_url text, creative_path text, starts_at timestamptz, ends_at timestamptz,
 budget_minor bigint not null default 0 check(budget_minor>=0), currency char(3) not null default 'GMD',
 payment_id uuid references public.billing_payments(id) on delete restrict,
 status text not null default 'draft' check(status in ('draft','pending_payment','pending_review','scheduled','active','paused','rejected','completed')),
 impressions bigint not null default 0, clicks bigint not null default 0, created_at timestamptz not null default now()
);
create table if not exists public.order_status_events (
 id uuid primary key default gen_random_uuid(), order_id uuid not null,
 status text not null, note text, changed_by uuid references auth.users(id), created_at timestamptz not null default now()
);
create index if not exists order_status_events_order_idx on public.order_status_events(order_id,created_at);
create table if not exists public.conversation_read_state (
 conversation_id uuid not null references public.conversations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 last_read_at timestamptz not null default now(), primary key(conversation_id,user_id)
);

-- RLS on every new private table.
do $$ declare t text; begin
 foreach t in array array['staff_roles','audit_events','billing_plans','billing_subscriptions','billing_payments','invoices','refund_requests','commission_entries','ad_campaigns','order_status_events','conversation_read_state'] loop
  execute format('alter table public.%I enable row level security',t);
 end loop;
end $$;

-- Public can read active plan catalogue only.
drop policy if exists billing_plans_public_active on public.billing_plans;
create policy billing_plans_public_active on public.billing_plans for select to anon,authenticated using(is_active=true);
-- Staff role visibility is self-only; management via trusted SQL/service process.
drop policy if exists staff_roles_self_read on public.staff_roles;
create policy staff_roles_self_read on public.staff_roles for select to authenticated using(user_id=auth.uid());
-- Staff-only audit access.
drop policy if exists audit_events_staff_read on public.audit_events;
create policy audit_events_staff_read on public.audit_events for select to authenticated using(public.findit_has_permission('view_audit'));
drop policy if exists audit_events_staff_insert on public.audit_events;
create policy audit_events_staff_insert on public.audit_events for insert to authenticated with check(public.findit_has_permission('view_admin'));
-- Company owner or finance/admin staff may see their company's billing records.
drop policy if exists subscriptions_owner_read on public.billing_subscriptions;
create policy subscriptions_owner_read on public.billing_subscriptions for select to authenticated using(exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid()) or public.findit_has_permission('view_finance'));
drop policy if exists payments_owner_read on public.billing_payments;
create policy payments_owner_read on public.billing_payments for select to authenticated using((company_id is not null and exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid())) or public.findit_has_permission('view_finance'));
drop policy if exists invoices_participant_read on public.invoices;
create policy invoices_participant_read on public.invoices for select to authenticated using((customer_id=auth.uid()) or (company_id is not null and exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid())) or public.findit_has_permission('view_finance'));
drop policy if exists refunds_participant_read on public.refund_requests;
create policy refunds_participant_read on public.refund_requests for select to authenticated using(requested_by=auth.uid() or public.findit_has_permission('manage_refunds'));
drop policy if exists refunds_customer_insert on public.refund_requests;
create policy refunds_customer_insert on public.refund_requests for insert to authenticated with check(requested_by=auth.uid() and status='requested');
drop policy if exists commissions_finance_read on public.commission_entries;
create policy commissions_finance_read on public.commission_entries for select to authenticated using(public.findit_has_permission('view_finance') or exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid()));
drop policy if exists ads_company_read on public.ad_campaigns;
create policy ads_company_read on public.ad_campaigns for select to authenticated using(exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid()) or public.findit_has_permission('manage_ads'));
drop policy if exists ads_company_insert on public.ad_campaigns;
create policy ads_company_insert on public.ad_campaigns for insert to authenticated with check(exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid()) and status='draft');
drop policy if exists order_events_participant_read on public.order_status_events;
create policy order_events_participant_read on public.order_status_events for select to authenticated using(public.findit_has_permission('manage_orders') or exists(select 1 from public.orders o where o.id=order_id and (to_jsonb(o)->>'customer_id'=auth.uid()::text or exists(select 1 from public.companies c where c.id=(to_jsonb(o)->>'company_id')::uuid and c.owner_id=auth.uid()))));
drop policy if exists conversation_read_state_owner on public.conversation_read_state;
create policy conversation_read_state_owner on public.conversation_read_state for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

-- Restrict direct client writes to financial truth tables. A provider webhook or
-- trusted server must perform verified state transitions using service role.
revoke insert,update,delete on public.billing_subscriptions,public.billing_payments,public.invoices,public.commission_entries from anon,authenticated;
revoke update,delete on public.staff_roles from anon,authenticated;
revoke insert,update,delete on public.audit_events from anon,authenticated;
revoke insert,update,delete on public.billing_plans from anon,authenticated;
revoke update,delete on public.refund_requests from anon,authenticated;
revoke update,delete on public.ad_campaigns from anon,authenticated;

comment on table public.billing_payments is 'Payment ledger. Only trusted server-side verified provider events may mark payments successful.';
comment on table public.staff_roles is 'Privileged staff registry; provision roles only through trusted owner-controlled process.';
comment on table public.commission_entries is 'Immutable commission calculation ledger; reverse with a compensating entry, do not overwrite history.';
comment on table public.audit_events is 'Administrative audit trail. Avoid storing secrets or full payment credentials.';
