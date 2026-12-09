-- FindIt Gambia: additive completion migration for the existing 14-table schema.
-- No existing table, trigger, function, policy, or bucket is dropped or replaced.
-- Apply to a staging project/backup first. This migration assumes the handover schema is accurate.

create extension if not exists pgcrypto;

-- Hierarchical category support and structured product specifications.
alter table public.categories add column if not exists parent_id uuid references public.categories(id) on delete set null;
alter table public.products add column if not exists specifications jsonb not null default '{}'::jsonb;
alter table public.products add column if not exists sku text;
alter table public.products add column if not exists availability_status text not null default 'available';
alter table public.products add column if not exists updated_at timestamptz default now();
-- Existing product table grants may be column-scoped; explicitly add only the new editable columns.
grant insert (specifications, sku, availability_status) on public.products to authenticated;
grant update (specifications, sku, availability_status, image_urls) on public.products to authenticated;

-- Only genuinely missing business entities are added. Core commerce continues to use
-- enquiries, quotations, orders, reviews, wishlists, ad_campaigns and notifications.
create table if not exists public.supplier_applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  business_name text not null check (length(trim(business_name)) between 2 and 160),
  business_type text,
  description text,
  phone text,
  email text,
  address text,
  city text,
  registration_reference text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  applicant_note text,
  admin_note text,
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.payment_records (
  id uuid primary key default gen_random_uuid(),
  payer_id uuid not null references auth.users(id) on delete restrict,
  purpose text not null check (purpose in ('order','subscription','advertising')),
  related_id uuid not null,
  amount numeric(14,2) not null check (amount > 0),
  currency text not null default 'GMD' check (currency = 'GMD'),
  method text not null check (method in ('mobile_money','bank_transfer','manual_reference','gateway')),
  provider text,
  reference text not null,
  proof_path text,
  status text not null default 'pending' check (status in ('pending','under_review','confirmed','rejected','refunded')),
  submitted_at timestamptz not null default now(),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  reviewer_note text,
  provider_transaction_id text,
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  unique (payer_id, idempotency_key),
  unique (method, reference)
);

create table if not exists public.subscription_plans (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code in ('free','basic','professional','premium')),
  name text not null,
  description text,
  price_gmd numeric(14,2) not null default 0 check (price_gmd >= 0),
  billing_period text not null default 'monthly' check (billing_period in ('monthly','yearly','one_time')),
  benefits jsonb not null default '[]'::jsonb,
  product_limit integer,
  featured_listing_limit integer not null default 0,
  is_active boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.supplier_subscriptions (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  plan_id uuid not null references public.subscription_plans(id),
  status text not null default 'pending_payment' check (status in ('pending_payment','active','expired','cancelled','past_due')),
  starts_at timestamptz,
  ends_at timestamptz,
  auto_renew boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  business_id uuid references public.businesses(id) on delete set null,
  order_id uuid references public.orders(id) on delete set null,
  subject text not null check (length(trim(subject)) between 3 and 180),
  message text not null check (length(trim(message)) between 5 and 10000),
  category text not null default 'general' check (category in ('general','order','payment','supplier','product','dispute','other')),
  status text not null default 'open' check (status in ('open','in_progress','resolved','closed')),
  admin_response text,
  assigned_to uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

insert into public.subscription_plans(code,name,description,price_gmd,billing_period,benefits,product_limit,featured_listing_limit)
values
 ('free','Free','Entry-level supplier presence. Configure commercial terms before launch.',0,'monthly','["Business profile","Basic product listings"]',5,0),
 ('basic','Basic','Starter growth plan. Price is configurable by administrators.',0,'monthly','["Expanded product listings","Enquiry management"]',25,1),
 ('professional','Professional','Growth plan. Price is configurable by administrators.',0,'monthly','["Higher product limits","Business analytics","Promotional tools"]',100,5),
 ('premium','Premium','Advanced plan. Price is configurable by administrators.',0,'monthly','["Premium storefront","Priority promotional placement","Advanced analytics"]',null,20)
on conflict (code) do nothing;

-- RLS on only the new tables. Existing policies remain untouched.
alter table public.supplier_applications enable row level security;
alter table public.payment_records enable row level security;
alter table public.subscription_plans enable row level security;
alter table public.supplier_subscriptions enable row level security;
alter table public.support_tickets enable row level security;

-- Re-runnable policy creation without dropping existing policies.
do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='supplier_applications' and policyname='supplier_applications_read_owner_admin') then
    create policy supplier_applications_read_owner_admin on public.supplier_applications for select to authenticated using (user_id = auth.uid() or public.is_admin());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='payment_records' and policyname='payment_records_read_owner_admin') then
    create policy payment_records_read_owner_admin on public.payment_records for select to authenticated using (payer_id = auth.uid() or public.is_admin());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='subscription_plans' and policyname='subscription_plans_public_active') then
    create policy subscription_plans_public_active on public.subscription_plans for select to anon, authenticated using (is_active = true);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='subscription_plans' and policyname='subscription_plans_admin_read') then
    create policy subscription_plans_admin_read on public.subscription_plans for select to authenticated using (public.is_admin());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='supplier_subscriptions' and policyname='supplier_subscriptions_owner_admin') then
    create policy supplier_subscriptions_owner_admin on public.supplier_subscriptions for select to authenticated using (exists (select 1 from public.businesses b where b.id=business_id and b.owner_id=auth.uid()) or public.is_admin());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='support_tickets' and policyname='support_tickets_owner_admin_read') then
    create policy support_tickets_owner_admin_read on public.support_tickets for select to authenticated using (user_id=auth.uid() or public.is_admin());
  end if;
end $$;

-- No direct client INSERT/UPDATE policies for payments, supplier approvals or subscription state.
-- Trusted RPCs enforce ownership and use the existing is_admin() function.
create or replace function public.findit_submit_supplier_application(
  p_business_name text, p_business_type text, p_description text,
  p_phone text, p_email text, p_address text, p_city text, p_registration_reference text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if length(trim(coalesce(p_business_name,''))) < 2 then raise exception 'Business name is required'; end if;
  if exists(select 1 from public.businesses where owner_id=v_user) then raise exception 'A business profile already exists for this account'; end if;
  insert into public.supplier_applications(user_id,business_name,business_type,description,phone,email,address,city,registration_reference)
  values(v_user,trim(p_business_name),p_business_type,left(p_description,4000),p_phone,p_email,p_address,p_city,p_registration_reference)
  on conflict(user_id) do update set business_name=excluded.business_name,business_type=excluded.business_type,
    description=excluded.description,phone=excluded.phone,email=excluded.email,address=excluded.address,
    city=excluded.city,registration_reference=excluded.registration_reference,
    status=case when public.supplier_applications.status='approved' then 'approved' else 'pending' end,
    updated_at=now()
  returning id into v_id;
  update public.profiles set account_role='supplier' where id=v_user;
  return v_id;
end $$;

create or replace function public.findit_admin_review_supplier(p_application_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare a public.supplier_applications%rowtype; v_business uuid;
begin
  if not public.is_admin() then raise exception 'Administrator permission required'; end if;
  if p_decision not in ('approve','reject') then raise exception 'Invalid decision'; end if;
  select * into a from public.supplier_applications where id=p_application_id for update;
  if not found then raise exception 'Application not found'; end if;
  update public.supplier_applications set status=case when p_decision='approve' then 'approved' else 'rejected' end,
    admin_note=left(coalesce(p_note,''),2000),reviewed_by=auth.uid(),reviewed_at=now(),updated_at=now() where id=a.id;
  if p_decision='approve' then
    insert into public.businesses(owner_id,business_name,description,phone,email,address,city,business_type,verification_status,is_active)
    values(a.user_id,a.business_name,a.description,a.phone,a.email,a.address,a.city,a.business_type,'verified',true)
    on conflict(owner_id) do update set business_name=excluded.business_name,description=excluded.description,
      phone=excluded.phone,email=excluded.email,address=excluded.address,city=excluded.city,
      business_type=excluded.business_type,verification_status='verified',is_active=true,updated_at=now()
    returning id into v_business;
    update public.profiles set account_role='supplier' where id=a.user_id;
    insert into public.notifications(user_id,title,message,notification_type,related_id)
    values(a.user_id,'Supplier application approved','Your business profile is approved. You can now manage your storefront and products.','verification',v_business);
  else
    insert into public.notifications(user_id,title,message,notification_type,related_id)
    values(a.user_id,'Supplier application update','Your supplier application was not approved. Please review the administrator note and contact support.','verification',a.id);
  end if;
  insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details)
  values(auth.uid(),'supplier_application_'||p_decision,'supplier_applications',a.id,jsonb_build_object('business_id',v_business,'note',left(coalesce(p_note,''),2000)));
  return v_business;
end $$;

create or replace function public.findit_create_order_from_quotation(p_quotation_id uuid,p_delivery_fee numeric default 0)
returns uuid language plpgsql security definer set search_path = '' as $$
declare q public.quotations%rowtype; e public.enquiries%rowtype; prod public.products%rowtype; v_id uuid; v_subtotal numeric(14,2); v_order_number text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_delivery_fee < 0 then raise exception 'Delivery fee cannot be negative'; end if;
  select * into q from public.quotations where id=p_quotation_id for update;
  if not found or q.customer_id<>auth.uid() then raise exception 'Quotation not found or not owned by this customer'; end if;
  if q.status <> 'accepted' then raise exception 'Only an accepted quotation can become an order'; end if;
  select * into e from public.enquiries where id=q.enquiry_id;
  if not found or e.customer_id<>auth.uid() then raise exception 'Related enquiry is unavailable'; end if;
  if exists(select 1 from public.orders where quotation_id=q.id) then raise exception 'An order already exists for this quotation'; end if;
  if e.product_id is not null then
    select * into prod from public.products where id=e.product_id for update;
    if not found or prod.business_id<>q.business_id then raise exception 'Quoted product is unavailable'; end if;
    if q.quantity<>trunc(q.quantity) then raise exception 'Tracked inventory orders must use whole-number quantities'; end if;
    if prod.stock_quantity<q.quantity then raise exception 'Insufficient stock to fulfil this quotation'; end if;
    update public.products set stock_quantity=stock_quantity-q.quantity,updated_at=now() where id=prod.id;
  end if;
  v_subtotal := round(q.unit_price*q.quantity,2);
  v_order_number := 'FG-'||to_char(now(),'YYMMDD')||'-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
  insert into public.orders(order_number,customer_id,business_id,quotation_id,subtotal,delivery_fee,total_amount,currency,status)
  values(v_order_number,q.customer_id,q.business_id,q.id,v_subtotal,p_delivery_fee,v_subtotal+p_delivery_fee,'GMD','pending') returning id into v_id;
  insert into public.notifications(user_id,title,message,notification_type,related_id)
  select owner_id,'New order received','A customer has placed an order from your accepted quotation.','order',v_id from public.businesses where id=q.business_id;
  return v_id;
end $$;

create or replace function public.findit_submit_payment(
  p_purpose text,p_related_id uuid,p_amount numeric,p_method text,p_reference text,
  p_provider text default null,p_proof_path text default null,p_idempotency_key text default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare v_uid uuid:=auth.uid(); v_id uuid; v_allowed boolean:=false;
begin
  if v_uid is null then raise exception 'Authentication required'; end if;
  if p_amount<=0 or p_amount>100000000 then raise exception 'Invalid payment amount'; end if;
  if length(trim(coalesce(p_reference,'')))=0 then raise exception 'A payment reference is required'; end if;
  if p_proof_path is not null then raise exception 'Payment proof uploads are not enabled yet; submit the reference only'; end if;
  if p_method not in ('mobile_money','bank_transfer','manual_reference','gateway') then raise exception 'Unsupported payment method'; end if;
  if p_purpose='order' then select exists(select 1 from public.orders where id=p_related_id and customer_id=v_uid and status<>'cancelled' and total_amount=p_amount) into v_allowed;
  elsif p_purpose='subscription' then select exists(select 1 from public.supplier_subscriptions s join public.businesses b on b.id=s.business_id join public.subscription_plans pl on pl.id=s.plan_id where s.id=p_related_id and b.owner_id=v_uid and pl.price_gmd=p_amount) into v_allowed;
  elsif p_purpose='advertising' then select exists(select 1 from public.ad_campaigns a join public.businesses b on b.id=a.business_id where a.id=p_related_id and b.owner_id=v_uid and a.budget=p_amount) into v_allowed;
  else raise exception 'Unsupported payment purpose'; end if;
  if not v_allowed then raise exception 'Payment item not found or not owned by this account'; end if;
  insert into public.payment_records(payer_id,purpose,related_id,amount,method,provider,reference,proof_path,idempotency_key)
  values(v_uid,p_purpose,p_related_id,p_amount,p_method,left(p_provider,100),trim(p_reference),p_proof_path,coalesce(nullif(p_idempotency_key,''),gen_random_uuid()::text))
  returning id into v_id;
  return v_id;
end $$;

create or replace function public.findit_admin_review_payment(p_payment_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  p public.payment_records%rowtype;
  o public.orders%rowtype;
  q public.quotations%rowtype;
  e public.enquiries%rowtype;
  v_product uuid;
begin
  if not public.is_admin() then raise exception 'Administrator permission required'; end if;
  if p_decision not in ('confirm','reject','refund') then raise exception 'Invalid payment decision'; end if;
  select * into p from public.payment_records where id=p_payment_id for update;
  if not found then raise exception 'Payment not found'; end if;

  if p_decision in ('confirm','reject') and p.status not in ('pending','under_review') then
    raise exception 'Only pending or under-review payments can be confirmed or rejected';
  end if;
  if p_decision='refund' and p.status<>'confirmed' then
    raise exception 'Only a previously confirmed payment can be marked refunded';
  end if;
  if p_decision='refund' and length(trim(coalesce(p_note,'')))<5 then
    raise exception 'Enter the external refund confirmation/reference after completing and verifying the refund outside FindIt Gambia';
  end if;

  -- Reconcile the related commercial record in the same transaction before changing
  -- the ledger status. A failed reconciliation rolls the whole transaction back.
  if p_decision='refund' and p.purpose='order' then
    select * into o from public.orders where id=p.related_id for update;
    if not found then raise exception 'Related order was not found'; end if;
    if o.status in ('processing','shipped','delivered') then
      raise exception 'This order has progressed beyond the safe automatic refund stage; resolve the fulfilment/dispute first';
    end if;
    if o.status in ('pending','confirmed') then
      if o.quotation_id is not null then
        select * into q from public.quotations where id=o.quotation_id;
        if found then
          select * into e from public.enquiries where id=q.enquiry_id;
          if found then v_product:=e.product_id; end if;
        end if;
      end if;
      if v_product is not null then
        update public.products set stock_quantity=stock_quantity+q.quantity,updated_at=now() where id=v_product;
      end if;
      update public.orders set status='cancelled',updated_at=now() where id=o.id;
    end if;
    -- Already-cancelled orders are left untouched: inventory was restored by the
    -- cancellation workflow, so this avoids a second stock credit.
  elsif p_decision='refund' and p.purpose='subscription' then
    update public.supplier_subscriptions set status='cancelled',updated_at=now()
      where id=p.related_id and status in ('pending_payment','active','past_due');
    if not found then raise exception 'Related subscription was not found or is no longer refundable'; end if;
  elsif p_decision='refund' and p.purpose='advertising' then
    update public.ad_campaigns set status='paused',updated_at=now()
      where id=p.related_id and status in ('pending','approved','paused');
    if not found then raise exception 'Related advertising campaign was not found or cannot be paused'; end if;
  end if;

  update public.payment_records
    set status=case p_decision when 'confirm' then 'confirmed' when 'reject' then 'rejected' else 'refunded' end,
        reviewed_by=auth.uid(),reviewed_at=now(),reviewer_note=left(coalesce(p_note,''),2000)
    where id=p.id;

  if p_decision='confirm' and p.purpose='order' then
    update public.orders set status='confirmed',updated_at=now() where id=p.related_id and status='pending';
  elsif p_decision='confirm' and p.purpose='subscription' then
    update public.supplier_subscriptions old_s set status='cancelled',updated_at=now()
      where old_s.business_id=(select new_s.business_id from public.supplier_subscriptions new_s where new_s.id=p.related_id)
        and old_s.id<>p.related_id and old_s.status='active';
    update public.supplier_subscriptions s
      set status='active',starts_at=now(),ends_at=case pl.billing_period when 'yearly' then now()+interval '1 year' when 'one_time' then null else now()+interval '1 month' end,updated_at=now()
      from public.subscription_plans pl where s.id=p.related_id and s.plan_id=pl.id;
  end if;

  insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details)
  values(auth.uid(),'payment_'||p_decision,'payment_records',p.id,
    jsonb_build_object('reference',p.reference,'purpose',p.purpose,'related_id',p.related_id,'note',left(coalesce(p_note,''),2000)));
  insert into public.notifications(user_id,title,message,notification_type,related_id)
  values(p.payer_id,'Payment update','Your payment reference '||p.reference||' has been '||case p_decision when 'confirm' then 'confirmed' when 'reject' then 'rejected' else 'marked refunded after external reconciliation' end||'.','payment',p.id);
  return p.id;
end $$;

create table if not exists public.ad_event_dedup (event_hash text primary key, campaign_id uuid not null references public.ad_campaigns(id) on delete cascade, event_type text not null check(event_type in ('impression','click')), created_at timestamptz not null default now());
alter table public.ad_event_dedup enable row level security;
revoke all on public.ad_event_dedup from public, anon, authenticated;
-- Explicit service-role privileges used by the deployed Edge Functions. These grants
-- do not grant any access to anon/authenticated users and do not alter existing RLS.
grant usage on schema public to service_role;
grant select, insert, delete on public.admin_users to service_role;
grant update (account_role) on public.profiles to service_role;
grant insert on public.admin_activity_logs to service_role;
grant select on public.ad_campaigns, public.businesses, public.products to service_role;
revoke all on public.ad_event_dedup from service_role;
grant usage on schema storage to service_role;
grant select on storage.buckets, storage.objects to service_role;

create or replace function public.findit_record_ad_event(p_campaign_id uuid,p_event text,p_event_hash text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare c public.ad_campaigns%rowtype; v_rows integer;
begin
  if p_event not in ('impression','click') then raise exception 'Invalid advertising event'; end if;
  if p_event_hash !~ '^[a-f0-9]{64}$' then raise exception 'Invalid advertising event token'; end if;
  select a.* into c from public.ad_campaigns a join public.businesses b on b.id=a.business_id
  where a.id=p_campaign_id and a.status='approved' and a.starts_at<=now() and a.ends_at>now()
    and b.is_active=true and b.verification_status='verified' for update of a;
  if not found then return false; end if;
  -- Deduplication and counter increment occur in one transaction. Edge Functions
  -- cannot write the dedup table directly; they can only execute this RPC.
  insert into public.ad_event_dedup(event_hash,campaign_id,event_type)
    values(p_event_hash,p_campaign_id,p_event) on conflict(event_hash) do nothing;
  get diagnostics v_rows = row_count;
  if v_rows=0 then return false; end if;
  if p_event='impression' then update public.ad_campaigns set impressions=impressions+1 where id=p_campaign_id;
  else update public.ad_campaigns set clicks=clicks+1 where id=p_campaign_id; end if;
  return true;
end $$;

create or replace function public.findit_submit_support_ticket(p_subject text,p_message text,p_category text default 'general',p_order_id uuid default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_business uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_order_id is not null and not exists(select 1 from public.orders where id=p_order_id and customer_id=auth.uid()) then raise exception 'Order is not owned by this account'; end if;
  select id into v_business from public.businesses where owner_id=auth.uid() limit 1;
  insert into public.support_tickets(user_id,business_id,order_id,subject,message,category)
  values(auth.uid(),v_business,p_order_id,trim(p_subject),trim(p_message),p_category) returning id into v_id;
  return v_id;
end $$;

-- Tight function grants: no anonymous access to privileged or financial functions.
revoke all on function public.findit_submit_supplier_application(text,text,text,text,text,text,text,text) from public, anon;
grant execute on function public.findit_submit_supplier_application(text,text,text,text,text,text,text,text) to authenticated;
revoke all on function public.findit_admin_review_supplier(uuid,text,text) from public, anon;
grant execute on function public.findit_admin_review_supplier(uuid,text,text) to authenticated;
revoke all on function public.findit_create_order_from_quotation(uuid,numeric) from public, anon;
grant execute on function public.findit_create_order_from_quotation(uuid,numeric) to authenticated;
revoke all on function public.findit_submit_payment(text,uuid,numeric,text,text,text,text,text) from public, anon;
grant execute on function public.findit_submit_payment(text,uuid,numeric,text,text,text,text,text) to authenticated;
revoke all on function public.findit_admin_review_payment(uuid,text,text) from public, anon;
grant execute on function public.findit_admin_review_payment(uuid,text,text) to authenticated;
revoke all on function public.findit_record_ad_event(uuid,text,text) from public, anon, authenticated;
grant execute on function public.findit_record_ad_event(uuid,text,text) to service_role;
revoke all on function public.findit_submit_support_ticket(text,text,text,uuid) from public, anon;
grant execute on function public.findit_submit_support_ticket(text,text,text,uuid) to authenticated;

-- Authenticated users can submit a supplier application only through the RPC above.
revoke insert, update, delete on public.supplier_applications from anon, authenticated;
revoke insert, update, delete on public.payment_records from anon, authenticated;
revoke insert, update, delete on public.supplier_subscriptions from anon, authenticated;
revoke insert, update, delete on public.support_tickets from anon, authenticated;
revoke insert, update, delete on public.subscription_plans from anon, authenticated;
-- Read permissions are subject to RLS.
grant select on public.supplier_applications,public.payment_records,public.subscription_plans,public.supplier_subscriptions,public.support_tickets to authenticated;
grant update on public.support_tickets to authenticated;
grant select on public.subscription_plans to anon;

-- Additive hardening: public ad campaign reads require an active, verified business.
do $$ begin
  -- This policy is migration-owned; recreate it so anonymous reads never call is_admin().
  if exists (select 1 from pg_policies where schemaname='public' and tablename='ad_campaigns' and policyname='findit_public_campaign_verified_business_guard') then
    drop policy findit_public_campaign_verified_business_guard on public.ad_campaigns;
  end if;
  if exists (select 1 from pg_policies where schemaname='public' and tablename='ad_campaigns' and policyname='findit_authenticated_campaign_verified_business_guard') then
    drop policy findit_authenticated_campaign_verified_business_guard on public.ad_campaigns;
  end if;
  create policy findit_public_campaign_verified_business_guard on public.ad_campaigns as restrictive for select to anon
    using (exists(select 1 from public.businesses b where b.id=business_id and b.is_active=true and b.verification_status='verified'));
  create policy findit_authenticated_campaign_verified_business_guard on public.ad_campaigns as restrictive for select to authenticated
    using (public.is_admin() or exists(select 1 from public.businesses b where b.id=business_id and b.is_active=true and b.verification_status='verified'));
end $$;

create or replace function public.findit_request_subscription(p_plan_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_business uuid; v_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select id into v_business from public.businesses where owner_id=auth.uid() and is_active=true and verification_status='verified';
  if v_business is null then raise exception 'An active verified supplier business is required'; end if;
  if not exists(select 1 from public.subscription_plans where id=p_plan_id and is_active=true) then raise exception 'Plan is unavailable'; end if;
  insert into public.supplier_subscriptions(business_id,plan_id,status) values(v_business,p_plan_id,'pending_payment') returning id into v_id;
  return v_id;
end $$;

create or replace function public.findit_submit_review(p_order_id uuid,p_rating integer,p_review_text text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare o public.orders%rowtype; v_product uuid; v_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_rating<1 or p_rating>5 then raise exception 'Rating must be between 1 and 5'; end if;
  select * into o from public.orders where id=p_order_id and customer_id=auth.uid() and status='delivered';
  if not found then raise exception 'A delivered order belonging to you is required'; end if;
  select e.product_id into v_product from public.quotations q join public.enquiries e on e.id=q.enquiry_id where q.id=o.quotation_id;
  insert into public.reviews(customer_id,business_id,product_id,order_id,rating,review_text,status)
  values(auth.uid(),o.business_id,v_product,o.id,p_rating,left(p_review_text,3000),'pending') returning id into v_id;
  return v_id;
end $$;

revoke all on function public.findit_request_subscription(uuid) from public, anon;
grant execute on function public.findit_request_subscription(uuid) to authenticated;
revoke all on function public.findit_submit_review(uuid,integer,text) from public, anon;
grant execute on function public.findit_submit_review(uuid,integer,text) to authenticated;


create or replace function public.findit_admin_upsert_category(p_id uuid,p_name text,p_description text,p_parent_id uuid default null,p_image_url text default null,p_active boolean default true)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if not public.is_admin() then raise exception 'Administrator permission required'; end if;
  if length(trim(coalesce(p_name,'')))<2 then raise exception 'Category name is required'; end if;
  if p_id is not null and p_parent_id=p_id then raise exception 'A category cannot be its own parent'; end if;
  if p_id is null then
    insert into public.categories(name,description,parent_id,image_url,is_active) values(trim(p_name),p_description,p_parent_id,p_image_url,p_active) returning id into v_id;
  else
    update public.categories set name=trim(p_name),description=p_description,parent_id=p_parent_id,image_url=p_image_url,is_active=p_active where id=p_id returning id into v_id;
    if v_id is null then raise exception 'Category not found'; end if;
  end if;
  insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details) values(auth.uid(),'category_upsert','categories',v_id,jsonb_build_object('name',p_name));
  return v_id;
end $$;
revoke all on function public.findit_admin_upsert_category(uuid,text,text,uuid,text,boolean) from public,anon;
grant execute on function public.findit_admin_upsert_category(uuid,text,text,uuid,text,boolean) to authenticated;

-- Administrator-only management policies on newly introduced operational tables.
do $$ begin
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='support_tickets' and policyname='support_tickets_admin_update') then
  create policy support_tickets_admin_update on public.support_tickets for update to authenticated using(public.is_admin()) with check(public.is_admin());
 end if;
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='supplier_subscriptions' and policyname='supplier_subscriptions_admin_update') then
  create policy supplier_subscriptions_admin_update on public.supplier_subscriptions for update to authenticated using(public.is_admin()) with check(public.is_admin());
 end if;
end $$;

create or replace function public.findit_admin_set_plan(p_id uuid,p_name text,p_description text,p_price numeric,p_period text,p_benefits jsonb,p_product_limit integer,p_active boolean)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if p_price is null or p_price<0 or p_period not in ('monthly','yearly','one_time') then raise exception 'Invalid plan price or billing period'; end if;
 update public.subscription_plans set name=trim(p_name),description=p_description,price_gmd=p_price,billing_period=p_period,
 benefits=coalesce(p_benefits,'[]'::jsonb),product_limit=p_product_limit,is_active=p_active,updated_at=now() where id=p_id returning id into v_id;
 if v_id is null then raise exception 'Plan not found'; end if;
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details) values(auth.uid(),'subscription_plan_updated','subscription_plans',v_id,jsonb_build_object('price_gmd',p_price,'active',p_active));
 return v_id;
end $$;

create or replace function public.findit_admin_set_subscription(p_subscription_id uuid,p_status text,p_end_at timestamptz default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare s public.supplier_subscriptions%rowtype;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if p_status not in ('active','expired','cancelled','past_due','pending_payment') then raise exception 'Invalid subscription status'; end if;
 select * into s from public.supplier_subscriptions where id=p_subscription_id for update;
 if not found then raise exception 'Subscription not found'; end if;
 if p_status='active' then update public.supplier_subscriptions old_s set status='cancelled',updated_at=now() where old_s.business_id=s.business_id and old_s.id<>s.id and old_s.status='active'; end if;
 update public.supplier_subscriptions set status=p_status,starts_at=case when p_status='active' and starts_at is null then now() else starts_at end,
 ends_at=coalesce(p_end_at,ends_at),updated_at=now() where id=s.id;
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details) values(auth.uid(),'subscription_'||p_status,'supplier_subscriptions',s.id,jsonb_build_object('business_id',s.business_id));
 return s.id;
end $$;
revoke all on function public.findit_admin_set_plan(uuid,text,text,numeric,text,jsonb,integer,boolean) from public,anon;
grant execute on function public.findit_admin_set_plan(uuid,text,text,numeric,text,jsonb,integer,boolean) to authenticated;
revoke all on function public.findit_admin_set_subscription(uuid,text,timestamptz) from public,anon;
grant execute on function public.findit_admin_set_subscription(uuid,text,timestamptz) to authenticated;

-- Quote acceptance and supplier order transitions are server-validated.
create or replace function public.findit_accept_quotation(p_quotation_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare q public.quotations%rowtype;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into q from public.quotations where id=p_quotation_id for update;
 if not found or q.customer_id<>auth.uid() then raise exception 'Quotation not found or not owned by you'; end if;
 if q.status<>'pending' then raise exception 'Only pending quotations can be accepted'; end if;
 if q.valid_until is not null and q.valid_until<=now() then update public.quotations set status='expired' where id=q.id; raise exception 'Quotation has expired'; end if;
 update public.quotations set status='accepted' where id=q.id;
 insert into public.notifications(user_id,title,message,notification_type,related_id)
 select b.owner_id,'Quotation accepted','The customer accepted your quotation. An order can now be created.','quotation',q.id from public.businesses b where b.id=q.business_id;
 return q.id;
end $$;

create or replace function public.findit_supplier_update_order_status(p_order_id uuid,p_status text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare o public.orders%rowtype; v_owner uuid;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_status not in ('processing','shipped','delivered','cancelled') then raise exception 'Invalid supplier status transition'; end if;
 select * into o from public.orders where id=p_order_id for update;
 if not found then raise exception 'Order not found'; end if;
 select owner_id into v_owner from public.businesses where id=o.business_id;
 if v_owner<>auth.uid() then raise exception 'You do not own this order'; end if;
 if not ((o.status='confirmed' and p_status in ('processing','cancelled')) or (o.status='processing' and p_status in ('shipped','cancelled')) or (o.status='shipped' and p_status='delivered')) then raise exception 'This order status transition is not allowed'; end if;
 update public.orders set status=p_status,updated_at=now() where id=o.id;
 if p_status='cancelled' then update public.products p set stock_quantity=p.stock_quantity+q.quantity,updated_at=now() from public.quotations q join public.enquiries e on e.id=q.enquiry_id where q.id=o.quotation_id and e.product_id=p.id; end if;
 insert into public.notifications(user_id,title,message,notification_type,related_id)
 values(o.customer_id,'Order status updated','Your order '||o.order_number||' is now '||p_status||'.','order',o.id);
 return o.id;
end $$;

revoke all on function public.findit_accept_quotation(uuid) from public,anon;
grant execute on function public.findit_accept_quotation(uuid) to authenticated;
revoke all on function public.findit_supplier_update_order_status(uuid,text) from public,anon;
grant execute on function public.findit_supplier_update_order_status(uuid,text) to authenticated;

create or replace function public.findit_admin_update_setting(p_key text,p_value jsonb,p_description text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if length(trim(coalesce(p_key,'')))<2 then raise exception 'Setting key is required'; end if;
 insert into public.platform_settings(setting_key,setting_value,description,updated_by)
 values(trim(p_key),coalesce(p_value,'{}'::jsonb),p_description,auth.uid())
 on conflict(setting_key) do update set setting_value=excluded.setting_value,description=excluded.description,updated_by=auth.uid(),updated_at=now()
 returning id into v_id;
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details) values(auth.uid(),'platform_setting_updated','platform_settings',v_id,jsonb_build_object('setting_key',p_key));
 return v_id;
end $$;
revoke all on function public.findit_admin_update_setting(text,jsonb,text) from public,anon;
grant execute on function public.findit_admin_update_setting(text,jsonb,text) to authenticated;

create or replace function public.findit_supplier_create_quotation(
 p_enquiry_id uuid,p_unit_price numeric,p_quantity numeric,p_terms text default null,p_valid_until timestamptz default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare e public.enquiries%rowtype; v_business uuid; v_id uuid;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_unit_price is null or p_quantity is null or p_unit_price<0 or p_quantity<=0 then raise exception 'Price must be non-negative and quantity must be greater than zero'; end if;
 if p_valid_until is not null and p_valid_until<=now() then raise exception 'Quotation expiry must be in the future'; end if;
 select id into v_business from public.businesses where owner_id=auth.uid() and is_active=true and verification_status='verified';
 if v_business is null then raise exception 'An active verified supplier business is required'; end if;
 select * into e from public.enquiries where id=p_enquiry_id and business_id=v_business for update;
 if not found or e.status='closed' then raise exception 'Enquiry not found or already closed'; end if;
 if e.product_id is not null and exists(select 1 from public.products where id=e.product_id and business_id=v_business and p_quantity<minimum_order_quantity) then raise exception 'Quoted quantity is below the product minimum order quantity'; end if;
 insert into public.quotations(enquiry_id,business_id,customer_id,unit_price,quantity,currency,terms,valid_until,status)
 values(e.id,v_business,e.customer_id,p_unit_price,p_quantity,'GMD',left(p_terms,4000),p_valid_until,'pending') returning id into v_id;
 update public.enquiries set status='responded',updated_at=now() where id=e.id;
 insert into public.notifications(user_id,title,message,notification_type,related_id)
 values(e.customer_id,'New supplier quotation','A supplier has submitted a quotation for your enquiry.','quotation',v_id);
 return v_id;
end $$;
revoke all on function public.findit_supplier_create_quotation(uuid,numeric,numeric,text,timestamptz) from public,anon;
grant execute on function public.findit_supplier_create_quotation(uuid,numeric,numeric,text,timestamptz) to authenticated;


create or replace function public.findit_supplier_create_campaign(
 p_campaign_name text,p_description text,p_product_id uuid,p_placement text,p_billing_model text,p_budget numeric,p_starts_at timestamptz,p_ends_at timestamptz
) returns uuid language plpgsql security definer set search_path = '' as $$
declare v_business uuid; v_id uuid;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select id into v_business from public.businesses where owner_id=auth.uid() and is_active=true and verification_status='verified';
 if v_business is null then raise exception 'An active verified supplier business is required'; end if;
 if length(trim(coalesce(p_campaign_name,'')))<2 or p_budget is null or p_budget<=0 or p_starts_at is null or p_ends_at is null or p_ends_at<=p_starts_at then raise exception 'Campaign name, positive budget and valid dates are required'; end if;
 if p_placement not in ('homepage','featured_products','category','search_results','featured_businesses') then raise exception 'Invalid campaign placement'; end if;
 if p_billing_model not in ('fixed','cpc','cpm') then raise exception 'Invalid billing model'; end if;
 if p_product_id is not null and not exists(select 1 from public.products where id=p_product_id and business_id=v_business and is_active=true) then raise exception 'Selected product does not belong to your business'; end if;
 insert into public.ad_campaigns(business_id,product_id,campaign_name,description,placement,billing_model,budget,currency,starts_at,ends_at,status)
 values(v_business,p_product_id,trim(p_campaign_name),left(p_description,2000),p_placement,p_billing_model,p_budget,'GMD',p_starts_at,p_ends_at,'pending') returning id into v_id;
 return v_id;
end $$;
revoke all on function public.findit_supplier_create_campaign(text,text,uuid,text,text,numeric,timestamptz,timestamptz) from public,anon;
grant execute on function public.findit_supplier_create_campaign(text,text,uuid,text,text,numeric,timestamptz,timestamptz) to authenticated;

-- Expose only the explicitly designated public payment-instructions setting.
create or replace function public.findit_get_public_payment_instructions()
returns jsonb language sql stable security definer set search_path = '' as $$
 select coalesce((select setting_value from public.platform_settings where setting_key='public_payment_instructions'),'{}'::jsonb);
$$;
revoke all on function public.findit_get_public_payment_instructions() from public;
grant execute on function public.findit_get_public_payment_instructions() to anon,authenticated;

create or replace function public.findit_admin_review_review(p_review_id uuid,p_decision text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare r public.reviews%rowtype;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if p_decision not in ('published','rejected') then raise exception 'Invalid review decision'; end if;
 select * into r from public.reviews where id=p_review_id for update;
 if not found then raise exception 'Review not found'; end if;
 update public.reviews set status=p_decision,updated_at=now() where id=r.id;
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details) values(auth.uid(),'review_'||p_decision,'reviews',r.id,jsonb_build_object('order_id',r.order_id));
 return r.id;
end $$;
revoke all on function public.findit_admin_review_review(uuid,text) from public,anon;
grant execute on function public.findit_admin_review_review(uuid,text) to authenticated;

create index if not exists supplier_applications_status_created_idx on public.supplier_applications(status,created_at desc);
create index if not exists payment_records_status_submitted_idx on public.payment_records(status,submitted_at desc);
create index if not exists payment_records_related_idx on public.payment_records(purpose,related_id);
create index if not exists supplier_subscriptions_business_status_idx on public.supplier_subscriptions(business_id,status);
create index if not exists support_tickets_status_created_idx on public.support_tickets(status,created_at desc);
create index if not exists ad_event_dedup_campaign_created_idx on public.ad_event_dedup(campaign_id,created_at desc);
create index if not exists categories_parent_id_idx on public.categories(parent_id);

create or replace function public.findit_admin_review_campaign(p_campaign_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare c public.ad_campaigns%rowtype;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if p_decision not in ('approve','reject') then raise exception 'Invalid campaign decision'; end if;
 select * into c from public.ad_campaigns where id=p_campaign_id for update;
 if not found then raise exception 'Campaign not found'; end if;
 if p_decision='approve' and not exists(select 1 from public.payment_records where purpose='advertising' and related_id=c.id and status='confirmed' and amount=c.budget) then raise exception 'Campaign payment must be independently verified before approval'; end if;
 update public.ad_campaigns set status=case when p_decision='approve' then 'approved' else 'rejected' end,
  approved_by=case when p_decision='approve' then auth.uid() else null end,
  approved_at=case when p_decision='approve' then now() else null end,
  rejection_reason=case when p_decision='reject' then left(coalesce(p_note,''),2000) else null end,
  updated_at=now() where id=c.id;
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details)
 values(auth.uid(),'campaign_'||p_decision,'ad_campaigns',c.id,jsonb_build_object('note',left(coalesce(p_note,''),2000)));
 return c.id;
end $$;
revoke all on function public.findit_admin_review_campaign(uuid,text,text) from public,anon;
grant execute on function public.findit_admin_review_campaign(uuid,text,text) to authenticated;

-- Protect advertising approval and metrics even if an older permissive UPDATE grant/policy exists.
create or replace function public.findit_protect_ad_campaign_fields()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_owner uuid; v_product_business uuid;
begin
 if public.is_admin() or auth.role()='service_role' then return new; end if;
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if tg_op='INSERT' then
  select owner_id into v_owner from public.businesses where id=new.business_id and is_active=true and verification_status='verified';
  if v_owner is distinct from auth.uid() then raise exception 'Only an active verified business owner can submit a campaign'; end if;
  if new.product_id is not null then
   select business_id into v_product_business from public.products where id=new.product_id and is_active=true;
   if v_product_business is distinct from new.business_id then raise exception 'Campaign product must belong to the same business'; end if;
  end if;
  new.status:='pending'; new.impressions:=0; new.clicks:=0; new.approved_by:=null; new.approved_at:=null; new.rejection_reason:=null;
 else
  select owner_id into v_owner from public.businesses where id=old.business_id;
  if v_owner is distinct from auth.uid() then raise exception 'Only the business owner can edit this campaign'; end if;
  if new.business_id is distinct from old.business_id or new.status is distinct from old.status
    or new.impressions is distinct from old.impressions or new.clicks is distinct from old.clicks
    or new.approved_by is distinct from old.approved_by or new.approved_at is distinct from old.approved_at
    or new.rejection_reason is distinct from old.rejection_reason then
    raise exception 'Campaign approval and performance fields are administrator-controlled';
  end if;
  if new.product_id is not null then
   select business_id into v_product_business from public.products where id=new.product_id and is_active=true;
   if v_product_business is distinct from new.business_id then raise exception 'Campaign product must belong to the same business'; end if;
  end if;
 end if;
 return new;
end $$;

do $$ begin
 if not exists(select 1 from pg_trigger where tgname='findit_protect_ad_campaign_fields' and tgrelid='public.ad_campaigns'::regclass) then
  create trigger findit_protect_ad_campaign_fields before insert or update on public.ad_campaigns
  for each row execute function public.findit_protect_ad_campaign_fields();
 end if;
end $$;

create or replace function public.findit_admin_review_existing_business(p_business_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare b public.businesses%rowtype;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if p_decision not in ('approve','reject') then raise exception 'Invalid business decision'; end if;
 select * into b from public.businesses where id=p_business_id for update;
 if not found then raise exception 'Business not found'; end if;
 update public.businesses set verification_status=case when p_decision='approve' then 'verified' else 'rejected' end,
  is_active=(p_decision='approve'),updated_at=now() where id=b.id;
 if p_decision='approve' then update public.profiles set account_role='supplier' where id=b.owner_id; end if;
 insert into public.notifications(user_id,title,message,notification_type,related_id)
 values(b.owner_id,case when p_decision='approve' then 'Business verified' else 'Business verification update' end,
  case when p_decision='approve' then 'Your business is verified and active on FindIt Gambia.' else 'Your business verification was rejected. Please contact support for details.' end,
  case when p_decision='approve' then 'verification' else 'verification' end,b.id);
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details)
 values(auth.uid(),'business_verification_'||p_decision,'businesses',b.id,jsonb_build_object('owner_id',b.owner_id,'note',left(coalesce(p_note,''),2000)));
 return b.id;
end $$;
revoke all on function public.findit_admin_review_existing_business(uuid,text,text) from public,anon;
grant execute on function public.findit_admin_review_existing_business(uuid,text,text) to authenticated;

-- Enforce configured product limits for suppliers at the database boundary.
create or replace function public.findit_enforce_product_plan_limit()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_owner uuid; v_limit integer; v_has_plan boolean:=false; v_count integer;
begin
 if public.is_admin() or auth.role()='service_role' then return new; end if;
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if tg_op='UPDATE' and (not new.is_active or old.is_active) then return new; end if;
 select owner_id into v_owner from public.businesses where id=new.business_id and is_active=true and verification_status='verified' for update;
 if v_owner is distinct from auth.uid() then raise exception 'Only an active verified business owner can publish products'; end if;
 select pl.product_limit into v_limit from public.supplier_subscriptions s join public.subscription_plans pl on pl.id=s.plan_id
 where s.business_id=new.business_id and s.status='active' and (s.ends_at is null or s.ends_at>now()) and pl.is_active=true
 order by s.created_at desc limit 1;
 v_has_plan:=found;
 if not v_has_plan then select product_limit into v_limit from public.subscription_plans where code='free' and is_active=true; end if;
 if v_limit is not null then
  select count(*) into v_count from public.products where business_id=new.business_id and is_active=true and (tg_op='INSERT' or id<>new.id);
  if v_count>=v_limit then raise exception 'Your current subscription product limit has been reached. Upgrade your plan or deactivate an existing listing.'; end if;
 end if;
 return new;
end $$;

do $$ begin
 if not exists(select 1 from pg_trigger where tgname='findit_enforce_product_plan_limit' and tgrelid='public.products'::regclass) then
  create trigger findit_enforce_product_plan_limit before insert or update on public.products
  for each row execute function public.findit_enforce_product_plan_limit();
 end if;
end $$;
