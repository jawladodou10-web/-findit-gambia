# Release and deployment checklist

## Build-time checks performed in this package build

- Previous ZIP inspected; old duplicate `marketplace_*` migration and old `app_metadata.platform_admin` review function removed from the new package.
- Frontend JavaScript parsed with Node `--check`.
- All four Edge Function TypeScript files parsed with TypeScript compiler using local Deno/remote-import declarations (this is a syntax check, not a Deno runtime or Supabase type integration test).
- HTML parsed with Python `HTMLParser`; local HTML asset paths checked.
- CSS opening/closing brace counts checked.
- Static script checked frontend RPC names/parameter keys against SQL definitions, allowed notification types, anonymous policy isolation, product column grants, service-role grants, ad-event RPC access and refund reconciliation branches.
- Internal frontend module path `js/app.js` → `js/config.js` checked by static inspection.
- Migrations reviewed for additive object names and absence of DROP TABLE / DROP TRIGGER / DROP FUNCTION. The corrective SQL recreates only the specifically named campaign policies introduced by the previous FindIt package, and leaves unrelated existing policies untouched.
- ZIP integrity checked after packaging.

These are static checks only. They do not prove live database compatibility or security.

## Not performed from this environment

- No live Supabase schema introspection.
- No PostgreSQL SQL parser/server execution or migration execution against a Supabase database.
- No RLS test with real customer/supplier/admin JWTs.
- No Edge Function deployment or invocation.
- No GitHub repository write or GitHub Pages deployment.
- No real browser/device end-to-end testing.
- No real mobile-money/bank gateway transaction or webhook test.
- No load, penetration, abuse, backup-restore or disaster-recovery test.

## Before production

- [ ] Export/backup the current Supabase database and confirm restore path.
- [ ] Apply migration to staging first.
- [ ] Confirm the original 14 tables, functions, triggers, RLS policies and grants remain present.
- [ ] Confirm no existing RLS policy was unintentionally broadened.
- [ ] Deploy all four Edge Functions and set secrets securely.
- [ ] Verify admin-operations checks `admin_users`, not profile role or metadata.
- [ ] Verify product-image-url only signs paths in eligible active verified product rows.
- [ ] Verify ad-event deduplicates events and public users cannot update counters.
- [ ] Test order number generation and uniqueness.
- [ ] Test payment amount matching and pending-only submission.
- [ ] Test that only an existing administrator can confirm payments.
- [ ] Test review submission only for the authenticated buyer's delivered order.
- [ ] Configure real bank transfer/mobile money instructions in platform settings.
- [ ] Select a payment provider and complete the official webhook adapter before online gateway claims.
- [ ] Configure real plan prices and limits; current zero prices are placeholders.
- [ ] Configure production domain/redirect allowlists and Edge Function CORS.
- [ ] Review legal terms, privacy notice, supplier terms, returns/refunds and complaint handling.
- [ ] Configure monitoring, rate limiting, backups, incident response and support ownership.
- [ ] Obtain an independent security review.

## Release decision

The ZIP is a deployable development release package, not a certified production-ready service. Production activation depends on live schema validation, successful migration, Edge Function deployment, real workflow/RLS testing, security review and payment-provider selection.
