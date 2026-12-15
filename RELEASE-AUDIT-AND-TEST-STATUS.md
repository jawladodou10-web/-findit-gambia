# FindIt Gambia — V4 Release Audit and Test Status

## What was inspected
- Opened the V3 ZIP and inspected its HTML, inline JavaScript, Supabase browser configuration, SQL foundation, role migration, setup notes, and sector seed list.
- Confirmed 24 sector definitions in the website and 24 sector seed rows in `supabase/schema.sql`.
- Confirmed the ZIP has the website at its root, with `index.html`, `supabase-config.js`, `assets/`, and `supabase/`.
- Checked the inline JavaScript with `node --check` after the V4 recovery-flow changes.
- Checked archive integrity after packaging.

## V4 changes
- Recovery callback is handled separately from ordinary sign-in routing.
- The app checks for a recovery session before claiming the reset link is verified.
- Invalid/expired recovery links show a clear error and request a fresh email.
- The password form requires matching passwords of at least 10 characters.
- After `auth.updateUser()` succeeds, the local Supabase session is signed out and the user is asked to sign in again with the new password.
- The existing mobile hamburger navigation, sector definitions, Supabase config, and role migration are retained.

## Important limitations — not certified production-ready
This is a correction to the current Stage 1/V3 website, not a complete Made-in-China-scale marketplace. Code inspection shows that:
- The homepage still includes illustrative/demo products and supplier examples.
- Buyer Centre metrics and several buyer functions are placeholders; full saved-product, quote comparison, order management, notifications, and buyer messaging workflows are not fully implemented in the interface.
- Supplier dashboard metrics and some showroom functionality are placeholders.
- Company profile, product, image, and RFQ handlers call Supabase, but they have not been exercised against the user's live project in this build environment.
- Product image upload depends on matching `storage.objects` policies and the private `product-images` bucket. The code does not prove those policies are correctly installed.
- Public image display from the private bucket needs signed-URL handling; do not assume ordinary public URLs will work.
- Supplier directory visibility is constrained by the schema's verified-company policy.
- Email confirmation and password recovery depend on Supabase Auth URL configuration, email templates, and SMTP delivery.

## Deployment and test requirements
1. Back up the GitHub repository and Supabase project before replacing files.
2. Upload this package and extract website files to the repository root. Preserve `.github/` and the existing Supabase schema.
3. Do not run `supabase/schema.sql` against the existing populated project; it is an initial foundation script.
4. The role migration `supabase/migrations/202612160001_auth_profile_roles.sql` is included for reference. Run it only if it has not already been applied, after reviewing it and backing up the database.
5. In Supabase Authentication → URL Configuration, allow the deployed GitHub Pages URL exactly: `https://jawladodou10-web.github.io/-findit-gambia/`.
6. Test with a buyer and supplier account: signup, email confirmation, login, role routing, refresh/session restoration, forgot-password email, reset form, password update, sign-out, and login with the new password.
7. Test company save, product submission, storage upload, image display, RFQ submission, and all 24 sector filters against the live Supabase project. Verify the resulting rows and RLS/storage policies.

## Honest status
Local static checks passed. Live Supabase, email, database, storage, and end-to-end browser tests have NOT been performed here. A green GitHub Actions check alone does not prove those features work.


## V5 additional code changes
- Added accessible show/hide eye buttons to every password input.
- Removed automatic role-dashboard navigation from Supabase SIGNED_IN auth callbacks to prevent recovery callbacks from being routed into a dashboard before PASSWORD_RECOVERY is processed. Explicit user sign-in and immediate signup still use the existing role-based navigation.
- Retained PASSWORD_RECOVERY event handling and explicit reset form display.
- No schema migration or SMTP change is included.

## V5 live test status
Static code and packaging checks do not prove the email link reaches the correct redirect URL. Supabase Redirect URL allow-list, Site URL, email template, SMTP delivery, and the full buyer/supplier recovery journey must be verified against the live project.
