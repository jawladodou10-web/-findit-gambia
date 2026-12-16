# FindIt Gambia V9 Upgrade

This ZIP keeps the existing V8 site files and adds the V9 additive commerce/billing/admin data foundation.

**Deploy the website:** upload/extract the contents of the `v5/` folder into the existing repository root using the same safe overlay workflow. Do not delete the repository's `.github/` directory or existing files that are not in this package.

**Upgrade Supabase:** back up first, then review and apply only `supabase/migrations/202612160004_commerce_billing_admin.sql`. Never run the starter `supabase/schema.sql` against the populated live database. Follow `supabase/V9-UPGRADE-GUIDE.md` and run `supabase/migrations/V9-POST-MIGRATION-CHECKS.sql`.

**Payment note:** payment collection is not live until a provider supporting Gambian merchant onboarding/settlement is selected and connected through a secure server-side integration. Do not add secret keys to `supabase-config.js` or `index.html`.

Read `V9-RELEASE-STATUS.md` before deployment; it lists included and outstanding work.
