# Backend integration and security plan

## Recommended architecture
- Static responsive web client hosted on GitHub Pages or a suitable app host.
- Supabase Auth for identity and session lifecycle.
- PostgreSQL for marketplace records, with RLS enabled and tested on every exposed table.
- Supabase Storage private buckets for supplier verification documents and product media; signed URLs for authorized viewing.
- Supabase Edge Functions for privileged operations, payment provider calls, webhook processing, RFQ fan-out, notifications and billing events.
- External email/SMS provider for transactional notifications.

## Critical server-side workflows
1. Auth registration creates a minimal profile. Supplier capability is granted only after supplier onboarding; administrator access is granted out-of-band.
2. Supplier product create/update validates ownership, category, required specifications and moderation status.
3. Buyer RFQ submission validates required fields, persists the RFQ and matches eligible suppliers.
4. Supplier quotation submission validates RFQ access, item quantities, validity and currency.
5. Buyer quote acceptance uses a transaction/Edge Function to prevent double acceptance and create the order.
6. Order transitions follow a state machine and create immutable history events.
7. Payment intent is created server-side. Provider webhook verifies signature, event identity and idempotency before recording settlement.
8. Subscription entitlement changes only after verified provider events.
9. Admin actions require server-side admin checks and write audit records.

## Payment integration prerequisite
No payment provider has been selected or configured. Choose a provider that explicitly supports Gambian merchant onboarding, GMD or agreed settlement currency, local payout, refunds and verified webhooks. Confirm merchant eligibility directly with the provider. Do not assume a provider supports The Gambia based only on its global marketing page.

## Release gates
- Automated unit and integration tests.
- RLS tests for buyer, supplier, unauthenticated and admin personas.
- Payment sandbox tests including duplicate, delayed, invalid-signature and out-of-order webhooks.
- Accessibility and mobile tests.
- Staging user acceptance tests for all three roles.
- Backup/restore and rollback plan.
