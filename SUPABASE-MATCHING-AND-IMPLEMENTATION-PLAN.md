# Supabase matching plan — preserve the existing live project

## Safety rule
The live project already contains application tables and customer/supplier data. Do not run `supabase/schema.sql` as a replacement schema. Do not drop tables, disable RLS, expose service-role keys or promote an account by editing user metadata. First export a schema-only backup and inspect the exact live columns, constraints, enums, triggers, RLS policies and Storage policies.

## Known application areas to reconcile
Profiles and trusted admin membership; companies; sectors; products; product_images; rfqs and private RFQ contacts; quotes; saved_products; conversations/messages; orders/order_items; notifications; reviews; complaints; memberships. The live schema has previously been reported to contain additional tables beyond the V5 starter schema. Confirm names/columns from the live database before migrations.

## Required schema domains for full scope
- Identity/permissions: profiles, admin_users, company memberships and role grants.
- Catalogue: sectors/categories, companies, products, product_images, moderation history.
- Sourcing: RFQs, private buyer contacts, supplier invitations/responses, enquiries and quotes.
- Engagement: saved products/suppliers, conversations, messages, notifications.
- Commerce: orders, order items, fulfilment events, refunds/disputes and reviews.
- Monetisation: subscription plans, company subscriptions, payment transactions, invoices, promotion/ad campaigns, commission rules/ledger and lead-credit ledger.
- Governance: complaints, admin audit log, account restrictions, platform settings.

## Required security model
- Buyer: read public published catalogue; manage only own profile, RFQs, private contacts, saved items, conversations and orders permitted by state.
- Supplier: manage only companies they own/are members of; manage own products, images, quotes, enquiries and fulfilment records.
- Admin: privileged reads/writes only when authenticated UID has trusted membership in admin_users; no user self-enrolment. Use database functions/RLS and server-side checks.
- Anonymous: read only deliberately public published catalogue and public company data; no private RFQs, contact details, messages, payment data or admin data.
- Storage: separate object paths by company/product/user; enforce ownership on upload/update/delete; use short-lived signed URLs for private media.

## Migration procedure
1. Inspect live schema and save a schema-only backup.
2. Map each current table/column/status to application queries; resolve mismatches before writing SQL.
3. Create additive migrations only (`CREATE TABLE IF NOT EXISTS`, additive columns/indexes/constraints after existence checks); no destructive schema replacement.
4. Add RLS policies after validating actual foreign keys and trusted admin membership mapping.
5. Deploy migrations to a staging project first; test buyer/supplier/admin/anonymous access and direct API calls.
6. Apply to production with backup and rollback plan; then configure payment provider secrets as server-side Edge Function secrets.

## Not safe to guess
Exact admin_users ID mapping, enum values, order/payment statuses, existing policy expressions, payment provider and webhook secrets must be verified live. This package intentionally does not include a speculative SQL migration that could damage the populated database.
