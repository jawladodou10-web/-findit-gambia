# FindIt Gambia — Complete Transformation Master Package

**Tagline:** Your Needs. Our Search. Your Best Deal.  
**Currency:** Gambian Dalasi (GMD)  
**Frontend:** Static HTML/CSS/JavaScript ES modules with Supabase JS v2  
**Backend:** Existing Supabase project, additive PostgreSQL migration and Edge Functions

This release rebuilds the previous starter around the 14 existing public tables described in the supplied technical handover. It does **not** create parallel `marketplace_products`, `marketplace_orders`, `marketplace_enquiries`, `marketplace_quotations`, `marketplace_reviews` or `marketplace_wishlists` tables.

## Start here

1. Read `README-FIRST.txt`.
2. Read `COMPLETE-SETUP-GUIDE.txt` before changing GitHub or Supabase.
3. Review `supabase/migrations/202612110001_existing_schema_completion.sql`.
4. Apply the single migration to a backup/staging environment first.
5. Deploy the four Edge Functions listed in `SUPABASE-SETUP.txt`.
6. Configure Edge Function secrets in Supabase, never in GitHub or browser code.
7. Publish the repository root with GitHub Pages.
8. Run `tests/SMOKE-TESTS.md` with separate buyer, supplier and administrator accounts.

## Existing infrastructure

- Supabase URL: `https://oxlbtmmthdctmjqkjdom.supabase.co`
- GitHub repository: `https://github.com/jawladou10-web/-findit-gambia`
- GitHub Pages: `https://jawladodou10-web.github.io/-findit-gambia/`
- Browser config is in `js/config.js` and contains only the public publishable key.

## Architecture

Core marketplace records continue to use the existing tables: `profiles`, `businesses`, `categories`, `products`, `enquiries`, `quotations`, `orders`, `reviews`, `wishlists`, `notifications`, `ad_campaigns`, `admin_users`, `admin_activity_logs`, and `platform_settings`.

The additive migration introduces only missing domain records: `supplier_applications`, `payment_records`, `subscription_plans`, `supplier_subscriptions`, `support_tickets`, and a private `ad_event_dedup` table. It also adds category hierarchy and structured product specifications. No existing table is dropped or renamed.

The application uses the existing `is_admin()` function and `admin_users` table as the authorization source. `profiles.account_role` is a display/workflow role, not an authorization boundary.

## Important release status

This is a substantial integrated implementation package, but it has **not** been connected to or tested against the live Supabase database from this environment. The migration is based on the supplied schema handover, not a fresh live schema dump. It must be reviewed and applied to a backup/staging environment before production. See `docs/FEATURE-MATRIX.md` and `docs/RELEASE-AND-TEST-CHECKLIST.md` for exact implemented, unverified and external-dependency boundaries.
