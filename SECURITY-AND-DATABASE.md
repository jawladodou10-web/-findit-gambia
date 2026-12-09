# Database architecture and security review notes

## Scope and assumptions

The migration is based on the exact schema description supplied in the technical handover. The live Supabase database was not introspected from this environment. Therefore, column names, function signatures, triggers, policies, grants and relationship names must be confirmed against a backup/staging copy before applying the migration.

The package does not drop, rename, recreate or intentionally weaken any of the 14 existing public tables. It does not replace `handle_new_user`, `is_admin`, the existing business/product protection triggers or `set_updated_at`.

## Existing tables reused

`profiles`, `businesses`, `categories`, `products`, `enquiries`, `quotations`, `orders`, `reviews`, `wishlists`, `notifications`, `ad_campaigns`, `admin_users`, `admin_activity_logs` and `platform_settings` remain the core marketplace data model.

## Additive database objects

See `supabase/migrations/202612110001_existing_schema_completion.sql` and the follow-up `202612120001_security_and_schema_corrections.sql`. Apply in timestamp order on a fresh setup; if the previous package migration was already applied, apply the corrective migration only. New tables exist only for concepts absent from the supplied model: supplier applications, payment ledger/reconciliation, subscription plans/subscriptions, support tickets and advertising event deduplication. Category hierarchy and product specifications are additive columns.

## Administrator authorization

- `public.is_admin()` backed by `public.admin_users` is authoritative.
- Frontend uses the RPC only to decide which dashboard to display; this is not a security boundary.
- Privileged SQL functions call `public.is_admin()` on the server.
- `admin-operations` checks the authenticated user UUID against `admin_users` using a server-side service-role client.
- `profiles.account_role` and Auth user metadata are not accepted as administrator proof.

## Ownership and workflows

- Supplier application submission binds the applicant to `auth.uid()`. Product insertion and reactivation check active verified business ownership and enforce the current active subscription product limit (or Free-plan fallback) in a database trigger.
- Supplier approval creates/updates the applicant's existing `businesses` row; business and product triggers remain in place.
- Supplier quotation creation derives the supplier business and customer from the enquiry, checks business ownership/verification and MOQ, and creates a customer notification. Customer quotation acceptance checks customer ownership and pending/valid state.
- Order creation checks the accepted quotation and customer ownership, calculates subtotal from quote unit price × quantity, and generates the unique order number on the server.
- Supplier order progression checks the business owner and allowed state transition.
- Payment submission checks ownership and exact related amount; records remain pending.
- Payment confirmation/refund/rejection is an administrator RPC and writes an audit log. Refund reconciliation is transactional: only confirmed payments can be marked refunded; order refunds cancel pending/confirmed orders and restore the deducted stock once, already-cancelled orders are not credited again, later fulfilment states are blocked for manual dispute handling, subscription refunds cancel the related subscription, and advertising refunds pause the related campaign. The admin interface requires an external refund reference; the `refunded` ledger state does not send money. An administrator must complete and independently verify the external refund first.
- Review submission checks that the authenticated customer owns a delivered order.
- Support tickets are submitted through a trusted RPC.

## RLS and grants

RLS is enabled on every new table. New client-side policies are limited to owner/admin reads and public active-plan reads. Payment records, supplier approvals, subscriptions and support tickets do not receive broad client insert/update/delete policies. Trusted RPCs perform writes.

The migrations add restrictive SELECT guards on `ad_campaigns`: anonymous users are checked only against the active/verified business condition and never execute `is_admin()`; authenticated users can additionally see records through the existing `is_admin()` authorization. The public subscription-plan policy reads active plans only and does not call `is_admin()`; a separate authenticated-only policy lets existing admins view inactive plans for management. These migration-owned policies are recreated by the corrective migration; unrelated existing policies are preserved.

The SQL does not rewrite broad existing grants. It explicitly adds authenticated column-level INSERT/UPDATE grants only for the new product fields (`specifications`, `sku`, `availability_status`) and `image_urls` update required by the upload workflow. The product edit payload omits protected `business_id`; only product creation supplies it, with the existing trigger and RLS ownership checks still authoritative. The Edge Function service role receives narrowly scoped table/column grants for admin operations, campaign/product reads, and private Storage metadata reads. The Edge Function has no direct privilege on `ad_event_dedup`; the service-role-only SECURITY DEFINER RPC performs the dedup insert and counter increment atomically. No anon/authenticated grants are added to `ad_event_dedup` or private storage. Confirm existing table/column grants on staging; do not solve a permission error by granting `ALL` to anon/authenticated.

## Private product storage

- Retains private bucket `product-images`.
- Browser uploads only JPEG/PNG/WebP up to 5 MB under `<business UUID>/<product UUID>/<file>`.
- Existing folder ownership policies remain the upload/update/delete guard.
- `product-image-url` uses a server-side secret to issue a 30-minute signed URL only when the file path is recorded in an active product and the associated business is active and verified. The service role has explicit SELECT permission on `products`, `businesses`, `storage.buckets` and `storage.objects` for these checks and signing operations.
- Do not make the bucket public to bypass signed URL failures.

## Advertising integrity

- Public campaigns must be approved, within their date window, and linked to an active verified business. The admin approval RPC requires a confirmed payment record.
- Public clients cannot update impression/click columns through the new design.
- The atomic `findit_record_ad_event(p_campaign_id, p_event, p_event_hash)` RPC is executable only by `service_role`. A new trigger also forces supplier campaign submissions to pending and blocks non-admin changes to campaign approval fields or metrics, even if an older update grant exists.
- `ad-event` validates the campaign and calls the service-role-only RPC. The RPC locks the campaign, inserts the deduplication hash, and increments the counter in one transaction. The Edge Function has no direct table access to `ad_event_dedup`. It limits repeated counts for the same campaign/event/network address/browser within a 10-minute bucket. This is basic abuse resistance, not enterprise bot detection; add WAF/rate-limiting and anomaly review before high-value advertising sales.

## Payments

No provider has been selected. The system records references and pending statuses only. `payment-webhook` intentionally returns 503. Do not deploy a generic endpoint that accepts browser-submitted success claims. Before enabling a provider, implement that provider's official signature verification, timestamp/replay protection, event idempotency, transaction lookup, amount/currency checks and reconciliation tests.

## Important review items before production

1. Confirm every table and column used by the migration exists exactly as described.
2. Confirm `is_admin()` is executable by authenticated users and behaves correctly for admins/non-admins.
3. Confirm existing triggers do not reject the approved-business upsert or product operations.
4. Inspect the exact existing RLS policies and table/column grants, especially `quotations`, `orders`, `businesses`, `products`, `ad_campaigns`, `reviews` and Storage.
5. Check the exact existing unique constraint for `wishlists`; the frontend deliberately avoids relying on it.
6. Check that the existing `product-images` folder policies allow the path format used by the app.
7. Review Edge Function CORS origins and secrets.
8. Have an independent reviewer inspect the SQL and Edge Functions before real payments or paid advertising go live.
