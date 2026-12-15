-- FindIt Gambia: initial database foundation (review before running).
-- This is not a complete production migration. Apply to a NEW/verified project
-- or after taking a database backup. Test policies with separate user accounts.
create extension if not exists pgcrypto;

do $$ begin
  create type public.company_verification as enum ('unsubmitted','pending','verified','rejected');
exception when duplicate_object then null; end $$;
do $$ begin
  create type public.listing_status as enum ('draft','pending_review','published','rejected','archived');
exception when duplicate_object then null; end $$;
do $$ begin
  create type public.rfq_status as enum ('open','closed','awarded','cancelled');
exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text, phone text, preferred_language text not null default 'en',
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.sectors (
 id uuid primary key default gen_random_uuid(), name text not null unique, slug text not null unique,
 icon text, description text, sort_order int not null default 0, is_active boolean not null default true
);
create table if not exists public.companies (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references public.profiles(id) on delete cascade,
 name text not null, slug text not null unique, description text, sector_id uuid references public.sectors(id),
 business_type text, registration_number text, phone text, email text, website text,
 address text, city text, region text, country text not null default 'The Gambia',
 verification_status public.company_verification not null default 'unsubmitted',
 logo_path text, cover_path text, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.products (
 id uuid primary key default gen_random_uuid(), company_id uuid not null references public.companies(id) on delete cascade,
 sector_id uuid references public.sectors(id), name text not null, slug text, description text,
 price numeric(14,2), currency char(3) not null default 'GMD', price_unit text, moq numeric(14,2), moq_unit text,
 stock_quantity numeric(14,2), location text, status public.listing_status not null default 'pending_review',
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.product_images (
 id uuid primary key default gen_random_uuid(), product_id uuid not null references public.products(id) on delete cascade,
 storage_path text not null, alt_text text, sort_order int not null default 0, created_at timestamptz not null default now()
);
create table if not exists public.rfqs (
 id uuid primary key default gen_random_uuid(), buyer_id uuid not null references public.profiles(id) on delete cascade,
 sector_id uuid references public.sectors(id), title text not null, details text not null, quantity text,
 target_budget numeric(14,2), currency char(3) not null default 'GMD', delivery_location text,
 needed_by date, status public.rfq_status not null default 'open', created_at timestamptz not null default now()
);
create table if not exists public.quotes (
 id uuid primary key default gen_random_uuid(), rfq_id uuid not null references public.rfqs(id) on delete cascade,
 supplier_company_id uuid not null references public.companies(id) on delete cascade,
 message text, unit_price numeric(14,2), currency char(3) not null default 'GMD', lead_time text,
 valid_until date, created_at timestamptz not null default now(), unique(rfq_id,supplier_company_id)
);
create table if not exists public.saved_products (
 buyer_id uuid not null references public.profiles(id) on delete cascade,
 product_id uuid not null references public.products(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(buyer_id,product_id)
);
create table if not exists public.conversations (
 id uuid primary key default gen_random_uuid(), buyer_id uuid not null references public.profiles(id) on delete cascade,
 supplier_company_id uuid not null references public.companies(id) on delete cascade,
 product_id uuid references public.products(id) on delete set null, created_at timestamptz not null default now()
);
create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(), conversation_id uuid not null references public.conversations(id) on delete cascade,
 sender_id uuid not null references public.profiles(id) on delete cascade, body text not null,
 created_at timestamptz not null default now()
);

create index if not exists products_company_idx on public.products(company_id);
create index if not exists products_sector_idx on public.products(sector_id);
create index if not exists products_status_idx on public.products(status);
create index if not exists rfqs_buyer_idx on public.rfqs(buyer_id);
create index if not exists quotes_rfq_idx on public.quotes(rfq_id);
create index if not exists messages_conversation_idx on public.messages(conversation_id,created_at);

-- Enable RLS. Policies below are starter policies and require security testing.
alter table public.profiles enable row level security;
alter table public.sectors enable row level security;
alter table public.companies enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.rfqs enable row level security;
alter table public.quotes enable row level security;
alter table public.saved_products enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;

do $$ begin
 create policy "Active sectors are public" on public.sectors for select using (is_active = true);
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Public company profiles" on public.companies for select using (verification_status='verified' or owner_id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Owners insert company" on public.companies for insert to authenticated with check (owner_id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Owners update company" on public.companies for update to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Published products public" on public.products for select using (status='published' or exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Company owners manage products" on public.products for all to authenticated using (exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid())) with check (exists(select 1 from public.companies c where c.id=company_id and c.owner_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Images visible with product" on public.product_images for select using (exists(select 1 from public.products p where p.id=product_id and (p.status='published' or exists(select 1 from public.companies c where c.id=p.company_id and c.owner_id=auth.uid()))));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Company owners manage product images" on public.product_images for all to authenticated using (exists(select 1 from public.products p join public.companies c on c.id=p.company_id where p.id=product_id and c.owner_id=auth.uid())) with check (exists(select 1 from public.products p join public.companies c on c.id=p.company_id where p.id=product_id and c.owner_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Users read own profile" on public.profiles for select to authenticated using(id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Users insert own profile" on public.profiles for insert to authenticated with check(id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Users update own profile" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Buyers manage own RFQs" on public.rfqs for all to authenticated using(buyer_id=auth.uid()) with check(buyer_id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Authenticated suppliers read open RFQs" on public.rfqs for select to authenticated using(status='open');
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Quote participants read quotes" on public.quotes for select to authenticated using(exists(select 1 from public.companies c where c.id=supplier_company_id and c.owner_id=auth.uid()) or exists(select 1 from public.rfqs r where r.id=rfq_id and r.buyer_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Company owners create quotes" on public.quotes for insert to authenticated with check(exists(select 1 from public.companies c where c.id=supplier_company_id and c.owner_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Company owners update quotes" on public.quotes for update to authenticated using(exists(select 1 from public.companies c where c.id=supplier_company_id and c.owner_id=auth.uid())) with check(exists(select 1 from public.companies c where c.id=supplier_company_id and c.owner_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Users manage own saved products" on public.saved_products for all to authenticated using(buyer_id=auth.uid()) with check(buyer_id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Conversation participants read" on public.conversations for select to authenticated using(buyer_id=auth.uid() or exists(select 1 from public.companies c where c.id=supplier_company_id and c.owner_id=auth.uid()));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Buyer creates conversation" on public.conversations for insert to authenticated with check(buyer_id=auth.uid());
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Conversation participants read messages" on public.messages for select to authenticated using(exists(select 1 from public.conversations v where v.id=conversation_id and (v.buyer_id=auth.uid() or exists(select 1 from public.companies c where c.id=v.supplier_company_id and c.owner_id=auth.uid()))));
exception when duplicate_object then null; end $$;
do $$ begin
 create policy "Conversation participants send messages" on public.messages for insert to authenticated with check(sender_id=auth.uid() and exists(select 1 from public.conversations v where v.id=conversation_id and (v.buyer_id=auth.uid() or exists(select 1 from public.companies c where c.id=v.supplier_company_id and c.owner_id=auth.uid()))));
exception when duplicate_object then null; end $$;

insert into public.sectors(name,slug,icon,description,sort_order) values
('Building & Construction','building-construction','🏗️','Materials, contractors, tools',1),('Agriculture & Food','agriculture-food','🌾','Produce, inputs, food processing',2),('Electronics & Electrical','electronics-electrical','⚡','Devices, appliances, components',3),('Vehicles & Transport','vehicles-transport','🚚','Vehicles, spare parts, logistics',4),('Machinery & Equipment','machinery-equipment','⚙️','Industrial and agricultural machinery',5),('Furniture & Home','furniture-home','🪑','Furniture and household products',6),('Apparel & Textiles','apparel-textiles','👕','Clothing, fabrics, footwear',7),('Health & Beauty','health-beauty','🧴','Personal care and beauty products',8),('Medical & Laboratory','medical-laboratory','🩺','Medical supplies and equipment',9),('Pharmaceuticals','pharmaceuticals','💊','Medicines and pharmacy supplies',10),('Packaging & Printing','packaging-printing','📦','Packaging, labels, printing',11),('Chemicals & Materials','chemicals-materials','🧪','Industrial and commercial materials',12),('Energy & Solar','energy-solar','☀️','Solar, generators, energy services',13),('Telecommunications & IT','telecommunications-it','💻','Computers, software, connectivity',14),('Office & School Supplies','office-school-supplies','📚','Stationery and learning equipment',15),('Hospitality & Catering','hospitality-catering','🍽️','Hotels, restaurants, catering',16),('Beauty, Cleaning & Sanitation','cleaning-sanitation','🧹','Cleaning and hygiene supplies',17),('Marine & Fishing','marine-fishing','🐟','Fishing gear, boats, seafood',18),('Security & Safety','security-safety','🦺','Protective and workplace safety',19),('Professional Services','professional-services','💼','Legal, accounting, consulting',20),('Construction Services','construction-services','👷','Engineering, installation, maintenance',21),('Wholesale & Retail','wholesale-retail','🏪','Distributors and general trading',22),('Logistics & Warehousing','logistics-warehousing','🚛','Freight, delivery, storage',23),('Arts, Crafts & Gifts','arts-crafts-gifts','🎨','Handmade goods and creative products',24)
on conflict(slug) do update set name=excluded.name,icon=excluded.icon,description=excluded.description,sort_order=excluded.sort_order;
