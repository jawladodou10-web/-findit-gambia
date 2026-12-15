# FindIt Gambia — Authentication and account navigation update

This update adds client-side buyer/supplier account routing, a password-recovery request and password-update flow, session restoration, and a more deliberate header account area.

## Before deployment
1. Back up the current GitHub repository and Supabase project.
2. Replace the website files with this package, keeping `index.html`, `supabase-config.js`, and `assets/` at the repository root.
3. Do not expose or add a Supabase service-role key. `supabase-config.js` must contain only the project URL and publishable/anon key.

## Required Supabase SQL migration
Run `supabase/migrations/202612160001_auth_profile_roles.sql` once in the Supabase SQL Editor. It ensures the `profiles.account_role` column exists and updates the existing `handle_new_user()` trigger function to persist `buyer` or `supplier` from Auth user metadata at signup. It does not delete or recreate user accounts.

Do not run the old `supabase/schema.sql` over the existing project as a substitute; that file is an initial foundation script, not a migration for the already-populated live database.

## Required Supabase Auth URL configuration
In Supabase Dashboard → Authentication → URL Configuration:
- Site URL: `https://jawladodou10-web.github.io/-findit-gambia/`
- Add this exact URL to Redirect URLs: `https://jawladodou10-web.github.io/-findit-gambia/`
- If you use a custom domain later, add its exact root and any required callback paths too.

The same site URL is used for email confirmation and password recovery. Email confirmation delivery and templates remain controlled by Supabase Auth / SMTP settings.

## What the browser flow now does
- Signup sends `full_name` and `account_role` as Auth metadata.
- When signup immediately creates a session, the app also attempts to upsert the profile; the SQL trigger is the reliable role-persistence path when email confirmation is required.
- Sign-in loads the saved role and routes buyers to Buyer Centre and suppliers to Supplier Centre.
- A restored session updates the account header and role-aware account area.
- Forgot Password sends a Supabase recovery email with an explicit `?auth_flow=recovery` callback marker so the app can distinguish password recovery from ordinary sign-in.
- The recovery callback is detected from the recovery marker or Supabase recovery event; the app keeps the new-password form visible even if Supabase emits a normal sign-in event during callback processing. Password updates use `auth.updateUser()`.
- Sign-out clears the session and returns to the homepage.

## Verification checklist
Test with separate buyer and supplier email addresses:
1. Sign up as buyer; confirm email if enabled; sign in; verify Buyer Centre opens.
2. Sign out; sign up as supplier; confirm email if enabled; sign in; verify Supplier Centre opens.
3. Refresh while signed in; verify the session and correct account navigation return.
4. Request password recovery; use the latest email link; confirm it opens the account page with the new-password form (not the Buyer/Supplier Centre); set and confirm a new password; then sign in with the new password.
5. Sign out and verify protected account links request sign-in.

A successful GitHub Actions run does not prove email delivery. Test email confirmation and recovery with real inboxes. For reliable production email delivery, configure a reputable SMTP provider in Supabase and review sender-domain authentication (SPF/DKIM/DMARC).


## V3 mobile navigation
On screens 620px wide or narrower, the account actions are placed inside the hamburger menu at the top-right. On wider screens, the horizontal account links remain visible. Test both buyer and supplier sessions on a mobile browser after deployment.
