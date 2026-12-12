# Release and deployment checklist

## Build-time checks performed in this package build

- Previous ZIP inspected; old duplicate `marketplace_*` migration and old `app_metadata.platform_admin` review function removed from the new package.
- Frontend JavaScript parsed with Node `--check`.
- HTML parsed with Python `HTMLParser`.
- CSS opening/closing brace counts checked.
- Internal frontend module path `js/app.js` → `js/config.js` checked by static inspection.
- Migration file reviewed for additive object names and absence of DROP TABLE / DROP POLICY / DROP TRIGGER statements.
- ZIP integrity checked after packaging.

These are static checks only. They do not prove live database compatibility or security.

## Supabase compatibility correction in this release

- `supabase/functions/ad-event/index.ts` now calls the live database's three-argument `findit_record_ad_event(uuid, text, text)` RPC.
- The function no longer inserts directly into `ad_event_dedup`; the database RPC performs deduplication and counter updates atomically.
- This correction is based on the read-only compatibility audit supplied for the existing Supabase project. It does not change or apply database migrations.
- The corrected Edge Function source is still not deployed by the GitHub Pages workflow. Deploy it only after comparing the currently deployed function and obtaining explicit approval.

## Not performed from this environment

- No live Supabase schema introspection.
- No SQL migration execution against a Supabase database.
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


## Release safety clarification
- The migration SQL files are reference-only in this archive. Do not execute them as part of the website upload.
- Live Supabase migration history and schema were not inspected during packaging.
- Edge Function source inclusion does not deploy functions. Compare with live deployments before any redeployment.
- The GitHub Actions workflow expects exactly `FindIt-Gambia-GitHub-Upload.zip`.
- Switching authentication modes clears password fields but retains the email address.
- Resend confirmation uses a separate email-only form mode; live Supabase email delivery remains unverified.
