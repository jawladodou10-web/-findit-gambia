# FindIt Gambia V8 — visible marketplace modules and implementation status

## What this release adds to the V7 source
- Adds persistent top-navigation links to Buyer Centre, Supplier Centre, Admin Centre, Marketplace Services and Membership & Promotions.
- Adds a dedicated Marketplace Services page visibly mapping RFQs, quotations, orders, messaging, saved items, notifications, reviews and disputes.
- Adds a dedicated Membership & Promotions page visibly mapping Free, Starter, Growth and Premium/Enterprise plans; featured products and storefronts; advertising; lead credits; commissions; sourcing services; optional verification processing; checkout; subscriptions; invoices; refunds; commission ledger and revenue reporting.
- Preserves the existing V7 source, logo, Supabase browser configuration, migrations and documentation.

## Important implementation boundary
This is a navigable website-source package and functional scope map, not a claim that every listed operation is already live. The existing V7 source still has preview-only or incomplete buyer/supplier operations. This release does not select a payment provider, implement hosted checkout or signed payment webhooks, or verify live Supabase schema/RLS/Storage. The new pages deliberately identify those dependencies rather than accepting payments or pretending data is connected.

## Before production
1. Reconcile the actual populated Supabase schema and policies; do not run the starter schema wholesale.
2. Implement and test each buyer/supplier/admin CRUD workflow against the reconciled schema.
3. Add secure server-side payment checkout, webhook signature verification, idempotency, subscriptions, invoice generation, refund/reversal ledger and provider reconciliation.
4. Confirm Gambian merchant onboarding, GMD and settlement support with the selected provider.
5. Test buyer, supplier and administrator accounts on mobile and desktop, including authorization and RLS denial tests.

## Static checks
The ZIP is tested for archive integrity. This does not establish live Supabase connectivity or payment readiness.
