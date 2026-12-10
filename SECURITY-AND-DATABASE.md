# Database architecture and security review notes

## Scope and assumptions

The migration is based on the exact schema description supplied in the technical handover. The live Supabase database was not introspected from this environment. Therefore, column names, function signatures, triggers, policies, grants and relationship names must be confirmed against a backup/staging copy before applying the migration.

The package does not drop, rename, recreate or intentionally weaken any of the 14 existing public tables. It does not replace `handle_new_user`, `is_admin`, the existing business/product protection triggers or `set_updated_at`.

## Existing tables reused

`profiles`, `businesses`, `categories`, `products`, `enquiries`, `quotations`, `orders`, `reviews`, `wishlists`, `notifications`, `ad_campaigns`, `admin_users`, `admin_activity_logs` and `platform_settings` remain the core marketplace data model.

## Additive database objects

See `supabase/migrations/202612110001_existing_schema_completion.sql`. New tables exist only for concepts absent from the supplied model: supplier applications, payment ledger/reconciliation, subscription plans/subscriptions, support tickets and advertising event deduplication. Category hierarchy and product specifications are additive columns.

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
- Payment confirmation/refund/rejection is an administrator RPC and writes an audit log.
- Review submission checks that the authenticated customer owns a delivered order.
- Support tickets are submitted through a trusted RPC.

## RLS and grants

RLS is enabled on every new table. New client-side policies are limited to owner/admin reads and public active-plan reads. Payment records, supplier approvals, subscriptions and support tickets do not receive broad client insert/update/delete policies. Trusted RPCs perform writes.

The migration adds a restrictive public SELECT guard on `ad_campaigns` so the campaign's business must still be active and verified. It does not replace existing policies. Verify how this restrictive policy combines with the actual existing campaign policies on staging.

The SQL does not attempt to rewrite all existing table grants or column-level grants because their exact live state must be inspected. Confirm them with Supabase SQL queries and preserve the existing least-privilege design. Do not solve a permission error by granting `ALL` to anon/authenticated.

## Private product storage

- Retains private bucket `product-images`.
- Browser uploads only JPEG/PNG/WebP up to 5 MB under `<business UUID>/<product UUID>/<file>`.
- Existing folder ownership policies remain the upload/update/delete guard.
- `product-image-url` uses a server-side secret to issue a 30-minute signed URL only when the file path is recorded in an active product and the associated business is active and verified.
- Do not make the bucket public to bypass signed URL failures.

## Advertising integrity

- Public campaigns must be approved, within their date window, and linked to an active verified business. The admin approval RPC requires a confirmed payment record.
- Public clients cannot update impression/click columns through the new design.
- The `findit_record_ad_event` counter function is executable only by `service_role`. A new trigger also forces supplier campaign submissions to pending and blocks non-admin changes to campaign approval fields or metrics, even if an older update grant exists.
- `ad-event` validates the campaign and inserts a deduplication hash before incrementing counters. It limits repeated counts for the same campaign/event/network address/browser within a 10-minute bucket. This is basic abuse resistance, not enterprise bot detection; add WAF/rate-limiting and anomaly review before high-value advertising sales.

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
