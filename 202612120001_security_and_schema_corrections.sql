-- FindIt Gambia corrective migration for installations that applied the earlier master ZIP.
-- Safe additive correction: updates only migration-owned policies/functions/grants.
-- It preserves the 14 existing core tables, existing admin_users/is_admin authorization,
-- existing triggers and the private product-images bucket.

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

-- Anonymous users can read active plan descriptions without executing is_admin().
drop policy if exists subscription_plans_public_active on public.subscription_plans;
create policy subscription_plans_public_active on public.subscription_plans
  for select to anon, authenticated using (is_active = true);
drop policy if exists subscription_plans_admin_read on public.subscription_plans;
create policy subscription_plans_admin_read on public.subscription_plans
  for select to authenticated using (public.is_admin());

-- Keep administrator visibility for authenticated admins, but never invoke is_admin()
-- in an anonymous policy expression.
drop policy if exists findit_public_campaign_verified_business_guard on public.ad_campaigns;
drop policy if exists findit_authenticated_campaign_verified_business_guard on public.ad_campaigns;
create policy findit_public_campaign_verified_business_guard on public.ad_campaigns as restrictive
  for select to anon
  using (exists(select 1 from public.businesses b where b.id=business_id and b.is_active=true and b.verification_status='verified'));
create policy findit_authenticated_campaign_verified_business_guard on public.ad_campaigns as restrictive
  for select to authenticated
  using (public.is_admin() or exists(select 1 from public.businesses b where b.id=business_id and b.is_active=true and b.verification_status='verified'));


-- Replace the earlier two-argument counter with an atomic dedup+counter RPC.
-- The Edge Function has no direct privilege on ad_event_dedup.
do $$ begin
  if to_regprocedure('public.findit_record_ad_event(uuid,text)') is not null then
    execute 'revoke all on function public.findit_record_ad_event(uuid,text) from public, anon, authenticated, service_role';
  end if;
end $$;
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
  insert into public.ad_event_dedup(event_hash,campaign_id,event_type)
    values(p_event_hash,p_campaign_id,p_event) on conflict(event_hash) do nothing;
  get diagnostics v_rows = row_count;
  if v_rows=0 then return false; end if;
  if p_event='impression' then update public.ad_campaigns set impressions=impressions+1 where id=p_campaign_id;
  else update public.ad_campaigns set clicks=clicks+1 where id=p_campaign_id; end if;
  return true;
end $$;
revoke all on function public.findit_record_ad_event(uuid,text,text) from public, anon, authenticated;
grant execute on function public.findit_record_ad_event(uuid,text,text) to service_role;
revoke all on public.ad_event_dedup from public, anon, authenticated, service_role;

-- Explicit least-privilege grants for newly added product columns and Edge Function access.
grant insert (specifications, sku, availability_status) on public.products to authenticated;
grant update (specifications, sku, availability_status, image_urls) on public.products to authenticated;
grant usage on schema public to service_role;
grant select, insert, delete on public.admin_users to service_role;
grant update (account_role) on public.profiles to service_role;
grant insert on public.admin_activity_logs to service_role;
grant select on public.ad_campaigns, public.businesses, public.products to service_role;

grant usage on schema storage to service_role;
grant select on storage.buckets, storage.objects to service_role;
