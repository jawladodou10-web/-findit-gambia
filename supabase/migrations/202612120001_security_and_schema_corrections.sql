-- FindIt Gambia corrective migration 202612120001.
-- Run after 202612110001 on a fresh setup. If migration 1 was already applied,
-- run this migration only. Validate against backup/staging before production.

drop policy if exists subscription_plans_public_active on public.subscription_plans;
create policy subscription_plans_public_active on public.subscription_plans
 for select to anon, authenticated using (is_active=true);
drop policy if exists subscription_plans_admin_read on public.subscription_plans;
create policy subscription_plans_admin_read on public.subscription_plans
 for select to authenticated using (public.is_admin());

drop policy if exists findit_public_campaign_verified_business_guard on public.ad_campaigns;
drop policy if exists findit_authenticated_campaign_verified_business_guard on public.ad_campaigns;
create policy findit_public_campaign_verified_business_guard on public.ad_campaigns as restrictive
 for select to anon using (exists(select 1 from public.businesses b where b.id=business_id and b.is_active=true and b.verification_status='verified'));
create policy findit_authenticated_campaign_verified_business_guard on public.ad_campaigns as restrictive
 for select to authenticated using (public.is_admin() or exists(select 1 from public.businesses b where b.id=business_id and b.is_active=true and b.verification_status='verified'));

do $$ begin
 if to_regprocedure('public.findit_record_ad_event(uuid,text)') is not null then
  execute 'revoke all on function public.findit_record_ad_event(uuid,text) from public, anon, authenticated, service_role';
 end if;
end $$;

create or replace function public.findit_record_ad_event(p_campaign_id uuid,p_event text,p_event_hash text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare c public.ad_campaigns%rowtype; v_rows integer;
begin
 if p_event is null or p_event not in ('impression','click') then raise exception 'Invalid advertising event'; end if;
 if p_event_hash is null or p_event_hash !~ '^[a-f0-9]{64}$' then raise exception 'Invalid advertising event token'; end if;
 select a.* into c from public.ad_campaigns a join public.businesses b on b.id=a.business_id
 where a.id=p_campaign_id and a.status='approved' and a.starts_at<=now() and a.ends_at>now()
 and b.is_active=true and b.verification_status='verified' for update of a;
 if not found then return false; end if;
 insert into public.ad_event_dedup(event_hash,campaign_id,event_type)
 values(p_event_hash,p_campaign_id,p_event) on conflict(event_hash) do nothing;
 get diagnostics v_rows=row_count;
 if v_rows=0 then return false; end if;
 if p_event='impression' then update public.ad_campaigns set impressions=impressions+1 where id=p_campaign_id;
 else update public.ad_campaigns set clicks=clicks+1 where id=p_campaign_id; end if;
 return true;
end $$;
revoke all on function public.findit_record_ad_event(uuid,text,text) from public, anon, authenticated;
grant execute on function public.findit_record_ad_event(uuid,text,text) to service_role;
revoke all on public.ad_event_dedup from public, anon, authenticated, service_role;

grant insert (specifications, sku, availability_status) on public.products to authenticated;
grant update (specifications, sku, availability_status, image_urls) on public.products to authenticated;
grant usage on schema public to service_role;
grant select, insert, delete on public.admin_users to service_role;
grant update (account_role) on public.profiles to service_role;
grant insert on public.admin_activity_logs to service_role;
grant select on public.ad_campaigns, public.businesses, public.products to service_role;
grant usage on schema storage to service_role;
grant select on storage.buckets, storage.objects to service_role;

create or replace function public.findit_admin_review_payment(p_payment_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare p public.payment_records%rowtype; o public.orders%rowtype; q public.quotations%rowtype; e public.enquiries%rowtype; v_product uuid;
begin
 if not public.is_admin() then raise exception 'Administrator permission required'; end if;
 if p_decision is null or p_decision not in ('confirm','reject','refund') then raise exception 'Invalid payment decision'; end if;
 select * into p from public.payment_records where id=p_payment_id for update;
 if not found then raise exception 'Payment not found'; end if;
 if p_decision in ('confirm','reject') and p.status not in ('pending','under_review') then raise exception 'Only pending or under-review payments can be confirmed or rejected'; end if;
 if p_decision='refund' and p.status<>'confirmed' then raise exception 'Only a previously confirmed payment can be marked refunded'; end if;
 if p_decision='refund' and length(trim(coalesce(p_note,'')))<5 then raise exception 'Enter the external refund confirmation/reference after completing and verifying the refund outside FindIt Gambia'; end if;
 if p_decision='refund' and p.purpose='order' then
  select * into o from public.orders where id=p.related_id for update;
  if not found then raise exception 'Related order was not found'; end if;
  if o.status in ('processing','shipped','delivered') then raise exception 'This order has progressed beyond the safe automatic refund stage; resolve the fulfilment/dispute first'; end if;
  if o.status in ('pending','confirmed') then
   if o.quotation_id is not null then
    select * into q from public.quotations where id=o.quotation_id;
    if found then select * into e from public.enquiries where id=q.enquiry_id; if found then v_product:=e.product_id; end if; end if;
   end if;
   if v_product is not null and q.id is not null then update public.products set stock_quantity=stock_quantity+q.quantity,updated_at=now() where id=v_product; end if;
   update public.orders set status='cancelled',updated_at=now() where id=o.id;
  end if;
 elsif p_decision='refund' and p.purpose='subscription' then
  update public.supplier_subscriptions set status='cancelled',updated_at=now() where id=p.related_id and status in ('pending_payment','active','past_due');
  if not found then raise exception 'Related subscription was not found or is no longer refundable'; end if;
 elsif p_decision='refund' and p.purpose='advertising' then
  update public.ad_campaigns set status='paused',updated_at=now() where id=p.related_id and status in ('pending','approved','paused');
  if not found then raise exception 'Related advertising campaign was not found or cannot be paused'; end if;
 end if;
 update public.payment_records set status=case p_decision when 'confirm' then 'confirmed' when 'reject' then 'rejected' else 'refunded' end,
 reviewed_by=auth.uid(),reviewed_at=now(),reviewer_note=left(coalesce(p_note,''),2000) where id=p.id;
 if p_decision='confirm' and p.purpose='order' then
  update public.orders set status='confirmed',updated_at=now() where id=p.related_id and status='pending';
 elsif p_decision='confirm' and p.purpose='subscription' then
  update public.supplier_subscriptions old_s set status='cancelled',updated_at=now()
  where old_s.business_id=(select new_s.business_id from public.supplier_subscriptions new_s where new_s.id=p.related_id) and old_s.id<>p.related_id and old_s.status='active';
  update public.supplier_subscriptions s set status='active',starts_at=now(),
  ends_at=case pl.billing_period when 'yearly' then now()+interval '1 year' when 'one_time' then null else now()+interval '1 month' end,updated_at=now()
  from public.subscription_plans pl where s.id=p.related_id and s.plan_id=pl.id;
 end if;
 insert into public.admin_activity_logs(admin_id,action,target_table,target_id,details)
 values(auth.uid(),'payment_'||p_decision,'payment_records',p.id,jsonb_build_object('reference',p.reference,'purpose',p.purpose,'related_id',p.related_id,'note',left(coalesce(p_note,''),2000)));
 insert into public.notifications(user_id,title,message,notification_type,related_id)
 values(p.payer_id,'Payment update','Your payment reference '||p.reference||' has been '||
 case p_decision when 'confirm' then 'confirmed' when 'reject' then 'rejected' else 'marked refunded after external reconciliation' end||'.','payment',p.id);
 return p.id;
end $$;
revoke all on function public.findit_admin_review_payment(uuid,text,text) from public, anon;
grant execute on function public.findit_admin_review_payment(uuid,text,text) to authenticated;

create or replace function public.findit_accept_quotation(p_quotation_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare q public.quotations%rowtype;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select * into q from public.quotations where id=p_quotation_id for update;
 if not found or q.customer_id<>auth.uid() then raise exception 'Quotation not found or not owned by you'; end if;
 if q.status<>'pending' then raise exception 'Only pending quotations can be accepted'; end if;
 if q.valid_until is not null and q.valid_until<=now() then update public.quotations set status='expired' where id=q.id; return null; end if;
 update public.quotations set status='accepted' where id=q.id;
 insert into public.notifications(user_id,title,message,notification_type,related_id)
 select b.owner_id,'Quotation accepted','The customer accepted your quotation. An order can now be created.','quotation',q.id from public.businesses b where b.id=q.business_id;
 return q.id;
end $$;
revoke all on function public.findit_accept_quotation(uuid) from public, anon;
grant execute on function public.findit_accept_quotation(uuid) to authenticated;
