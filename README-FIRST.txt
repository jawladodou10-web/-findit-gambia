FINDIT GAMBIA — READ THIS FIRST

This package is built to extend your existing Supabase project. It is not a new Supabase project and it does not intentionally replace your 14 existing public tables.

YOUR EXISTING PUBLIC FRONTEND SETTINGS
Supabase URL: https://oxlbtmmthdctmjqkjdom.supabase.co
GitHub repository: https://github.com/jawladou10-web/-findit-gambia
GitHub Pages URL: https://jawladou10-web.github.io/-findit-gambia/

The public publishable key is in js/config.js. A publishable key is intended for browser use. NEVER add a service-role key, database password or payment-provider secret to js/config.js, HTML, GitHub Pages or any other frontend file.

BEFORE YOU APPLY THE DATABASE MIGRATION
1. Open Supabase Dashboard > SQL Editor and create/download a database backup if available on your plan. At minimum, export the current schema and keep a copy of your current SQL definitions.
2. Read docs/SECURITY-AND-DATABASE.md.
3. Review both SQL files in `supabase/migrations/` in timestamp order.
4. Run them in a staging/backup environment first. Do not run them blindly on the live project.
5. If you already applied the earlier ZIP's `202612110001_existing_schema_completion.sql`, run only the new corrective migration `202612120001_security_and_schema_corrections.sql`.
6. If this is a fresh install of this corrected package, run `202612110001_existing_schema_completion.sql` first, then `202612120001_security_and_schema_corrections.sql`.
7. If any SQL statement fails, stop and keep the error message. Do not delete existing objects to force the migration through.

MIGRATION ORDER
Fresh corrected-package install: run in this exact order:
1. `supabase/migrations/202612110001_existing_schema_completion.sql`
2. `supabase/migrations/202612120001_security_and_schema_corrections.sql`

If you already applied the previous package's first migration, run only step 2. The second migration corrects notification types, anonymous policy expressions, product column grants, service-role grants and payment-refund reconciliation.

It assumes your supplied handover matches the live schema, including public.is_admin(), the existing triggers, the listed column names and the private product-images bucket.

EDGE FUNCTIONS TO DEPLOY
- admin-operations (JWT verification ON)
- ad-event (JWT verification OFF; endpoint validates campaign state and deduplicates events)
- product-image-url (JWT verification OFF; returns short-lived signed URLs only for public eligible product images)
- payment-webhook (JWT verification OFF; intentionally returns 503 until a real provider adapter is implemented)

Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY as Supabase Edge Function secrets for admin-operations, ad-event and product-image-url. The payment-webhook function does not need a service-role key in this disabled state. Never put these secrets in GitHub or in the frontend.

PAYMENTS
Manual bank-transfer/mobile-money/reference submission is supported as a pending payment record. Only an administrator can confirm it after independently verifying receipt. No mobile-money or bank gateway has been integrated or tested. The payment-webhook is deliberately fail-closed. A payment marked `refunded` is an administrator's ledger reconciliation after the actual external refund has been completed and independently checked; this package does not transfer funds. Order refunds are blocked once fulfilment has reached processing/shipped/delivered; those cases require manual dispute resolution.

GITHUB PAGES
Upload the extracted application contents to the repository root, preserving folders. Do not upload the ZIP as the website itself. The package includes a GitHub Actions unpack workflow, but for the first iPhone upload you must bootstrap that workflow using the instructions in COMPLETE-SETUP-GUIDE.txt.

TESTING
JavaScript syntax, HTML parsing, CSS brace balance and ZIP integrity were checked in the build environment. No live Supabase SQL execution, Edge Function deployment, browser end-to-end test, payment test or real GitHub Pages deployment was performed here. Complete tests/SMOKE-TESTS.md after deployment.
