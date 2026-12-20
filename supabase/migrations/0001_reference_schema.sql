-- FindIt Gambia reference schema for a NEW staging database only.
-- NOT approved for the user's existing production Supabase project.
create extension if not exists pgcrypto;

create type public.marketplace_role as enum ('buyer','supplier','admin');
create type public.review_state as enum ('pending','approved','rejected','suspended');
create type public.rfq_state as enum ('draft','open','closed','awarded','cancelled');
create type public.quote_state as enum ('draft','submitted','revised','accepted','rejected','withdrawn','expired');
create type public.order_state as enum ('awaiting_payment','confirmed','processing','ready_to_ship','shipped','delivered','completed','cancelled','disputed');
create type public.subscription_state as enum ('trialing','active','past_due','cancelled','expired');

create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 phone text,
 avatar_path text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.user_roles (
 user_id uuid not null references auth.users(id) on delete cascade,
 role public.marketplace_role not null,
 granted_by uuid references auth.users(id),
 granted_at timestamptz not null default now(),
 primary key(user_id,role)
);
create table public.sectors (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 slug text not null unique,
 active boolean not null default true,
 sort_order int not null default 0
);
create table public.categories (
 id uuid primary key default gen_random_uuid(),
 sector_id uuid not null references public.sectors(id),
 parent_id uuid references public.categories(id),
 name text not null,
 slug text not null,
 active boolean not null default true,
 unique(sector_id,slug)
);
create table public.companies (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id),
 legal_name text not null,
 display_name text not null,
 registration_number text,
 description text,
 sector_id uuid references public.sectors(id),
 country_code char(2) not null default 'GM',
 city text,
 address text,
 phone text,
 email text,
 logo_path text,
 verification_status public.review_state not null default 'pending',
 verified_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.company_members (
 company_id uuid not null references public.companies(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 member_role text not null check(member_role in ('owner','manager','catalogue','sales','fulfilment')),
 created_at timestamptz not null default now(),
 primary key(company_id,user_id)
);
create table public.verification_documents (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id) on delete cascade,
 storage_path text not null,
 document_type text not null,
 review_status public.review_state not null default 'pending',
 reviewed_by uuid references auth.users(id),
 review_note text,
 created_at timestamptz not null default now()
);
create table public.products (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id),
 category_id uuid references public.categories(id),
 name text not null,
 slug text not null,
 description text not null,
 specifications jsonb not null default '{}',
 price numeric(14,2),
 currency char(3) not null default 'GMD',
 price_unit text,
 moq numeric(14,3) not null default 1 check(moq>0),
 stock_quantity numeric(14,3),
 lead_time_days int,
 status public.review_state not null default 'pending',
 featured_until timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(company_id,slug)
);
create table public.product_images (
 id uuid primary key default gen_random_uuid(),
 product_id uuid not null references public.products(id) on delete cascade,
 storage_path text not null,
 alt_text text,
 sort_order int not null default 0,
 created_at timestamptz not null default now()
);
create table public.rfqs (
 id uuid primary key default gen_random_uuid(),
 buyer_id uuid not null references auth.users(id),
 title text not null,
 description text not null,
 category_id uuid references public.categories(id),
 quantity numeric(14,3) not null check(quantity>0),
 unit text not null,
 delivery_country char(2) not null default 'GM',
 delivery_city text,
 target_price numeric(14,2),
 currency char(3) not null default 'GMD',
 deadline timestamptz,
 status public.rfq_state not null default 'draft',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.rfq_attachments (
 id uuid primary key default gen_random_uuid(),
 rfq_id uuid not null references public.rfqs(id) on delete cascade,
 storage_path text not null,
 file_name text not null,
 created_at timestamptz not null default now()
);
create table public.rfq_invitations (
 rfq_id uuid not null references public.rfqs(id) on delete cascade,
 company_id uuid not null references public.companies(id) on delete cascade,
 invited_at timestamptz not null default now(),
 response_status text not null default 'invited',
 primary key(rfq_id,company_id)
);
create table public.quotes (
 id uuid primary key default gen_random_uuid(),
 rfq_id uuid not null references public.rfqs(id),
 buyer_id uuid not null references auth.users(id),
 company_id uuid not null references public.companies(id),
 revision int not null default 1,
 currency char(3) not null default 'GMD',
 subtotal numeric(14,2) not null default 0,
 delivery_cost numeric(14,2) not null default 0,
 total numeric(14,2) not null default 0,
 delivery_days int,
 valid_until timestamptz,
 payment_terms text,
 notes text,
 status public.quote_state not null default 'draft',
 created_at timestamptz not null default now(),
 unique(rfq_id,company_id,revision)
);
create table public.quote_items (
 id uuid primary key default gen_random_uuid(),
 quote_id uuid not null references public.quotes(id) on delete cascade,
 description text not null,
 quantity numeric(14,3) not null check(quantity>0),
 unit_price numeric(14,2) not null check(unit_price>=0),
 line_total numeric(14,2) generated always as (quantity*unit_price) stored
);
create table public.conversations (
 id uuid primary key default gen_random_uuid(),
 rfq_id uuid references public.rfqs(id),
 buyer_id uuid not null references auth.users(id),
 company_id uuid not null references public.companies(id),
 created_at timestamptz not null default now()
);
create table public.messages (
 id uuid primary key default gen_random_uuid(),
 conversation_id uuid not null references public.conversations(id) on delete cascade,
 sender_id uuid not null references auth.users(id),
 body text not null,
 attachment_path text,
 read_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.orders (
 id uuid primary key default gen_random_uuid(),
 order_number text not null unique,
 quote_id uuid not null unique references public.quotes(id),
 buyer_id uuid not null references auth.users(id),
 company_id uuid not null references public.companies(id),
 currency char(3) not null,
 subtotal numeric(14,2) not null,
 delivery_cost numeric(14,2) not null default 0,
 total numeric(14,2) not null,
 status public.order_state not null default 'awaiting_payment',
 delivery_address jsonb not null default '{}',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.order_events (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.orders(id) on delete cascade,
 actor_id uuid references auth.users(id),
 old_status public.order_state,
 new_status public.order_state not null,
 note text,
 created_at timestamptz not null default now()
);
create table public.reviews (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.orders(id),
 buyer_id uuid not null references auth.users(id),
 company_id uuid not null references public.companies(id),
 rating int not null check(rating between 1 and 5),
 review_text text,
 status public.review_state not null default 'pending',
 created_at timestamptz not null default now(),
 unique(order_id,buyer_id)
);
create table public.complaints (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.orders(id),
 opened_by uuid not null references auth.users(id),
 reason text not null,
 description text not null,
 status text not null default 'open',
 resolution text,
 assigned_admin uuid references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.membership_plans (
 id uuid primary key default gen_random_uuid(),
 code text not null unique,
 name text not null,
 monthly_price numeric(14,2) not null check(monthly_price>=0),
 currency char(3) not null default 'GMD',
 entitlements jsonb not null default '{}',
 active boolean not null default true
);
create table public.subscriptions (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id),
 plan_id uuid not null references public.membership_plans(id),
 status public.subscription_state not null default 'trialing',
 provider text,
 provider_customer_id text,
 provider_subscription_id text unique,
 current_period_start timestamptz,
 current_period_end timestamptz,
 cancel_at_period_end boolean not null default false,
 created_at timestamptz not null default now()
);
create table public.invoices (
 id uuid primary key default gen_random_uuid(),
 subscription_id uuid references public.subscriptions(id),
 company_id uuid not null references public.companies(id),
 invoice_number text not null unique,
 amount numeric(14,2) not null,
 currency char(3) not null default 'GMD',
 status text not null,
 due_at timestamptz,
 paid_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.ad_campaigns (
 id uuid primary key default gen_random_uuid(),
 company_id uuid not null references public.companies(id),
 campaign_type text not null check(campaign_type in ('featured_product','supplier_spotlight','homepage_banner','category_sponsor')),
 title text not null,
 creative_path text,
 target_category_id uuid references public.categories(id),
 starts_at timestamptz not null,
 ends_at timestamptz not null,
 budget numeric(14,2) not null check(budget>=0),
 currency char(3) not null default 'GMD',
 status public.review_state not null default 'pending',
 approved_by uuid references auth.users(id),
 created_at timestamptz not null default now(),
 check(ends_at>starts_at)
);
create table public.payment_events (
 id uuid primary key default gen_random_uuid(),
 provider text not null,
 provider_event_id text not null,
 event_type text not null,
 payload jsonb not null,
 signature_verified boolean not null default false,
 processed_at timestamptz,
 created_at timestamptz not null default now(),
 unique(provider,provider_event_id)
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 title text not null,
 body text not null,
 read_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.audit_events (
 id uuid primary key default gen_random_uuid(),
 actor_id uuid references auth.users(id),
 action text not null,
 entity_type text not null,
 entity_id uuid,
 metadata jsonb not null default '{}',
 created_at timestamptz not null default now()
);

create index products_category_status_idx on public.products(category_id,status);
create index products_company_idx on public.products(company_id);
create index rfqs_buyer_status_idx on public.rfqs(buyer_id,status);
create index quotes_buyer_idx on public.quotes(buyer_id,status);
create index orders_buyer_idx on public.orders(buyer_id,status);
create index messages_conversation_created_idx on public.messages(conversation_id,created_at);

-- RLS is enabled as a fail-closed baseline. Add reviewed, role-aware policies before exposing tables.
do $$ declare t text; begin
 foreach t in array array['profiles','user_roles','sectors','categories','companies','company_members','verification_documents','products','product_images','rfqs','rfq_attachments','rfq_invitations','quotes','quote_items','conversations','messages','orders','order_events','reviews','complaints','membership_plans','subscriptions','invoices','ad_campaigns','payment_events','notifications','audit_events']
 loop execute format('alter table public.%I enable row level security',t); end loop;
end $$;

insert into public.membership_plans(code,name,monthly_price,entitlements) values
('starter','Starter',0,'{"active_products":5,"featured_slots":0,"analytics":"basic"}'),
('growth','Growth',750,'{"active_products":50,"featured_slots":3,"analytics":"monthly","priority_directory":true}'),
('professional','Professional',1800,'{"active_products":-1,"featured_slots":10,"analytics":"advanced","priority_directory":true,"ad_credits":true}')
on conflict(code) do nothing;

-- Deliberately no permissive policies and no self-assignment of admin roles.
-- Implement least-privilege policies and SECURITY DEFINER functions only after a threat-model review.
