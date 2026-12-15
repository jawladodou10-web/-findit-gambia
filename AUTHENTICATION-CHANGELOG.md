# Authentication correction changelog

- Added role-aware post-login routing: buyer → Buyer Centre; supplier → Supplier Centre.
- Added session restoration and a signed-in header state.
- Added sign-out handling that returns to the homepage.
- Added Forgot Password email request using Supabase Auth.
- Added password recovery callback handling and password confirmation/update form.
- Added signup metadata for full name and buyer/supplier role.
- Improved header placement: search remains central; account actions sit in the right-side header area and adapt to mobile widths.
- Added SQL migration to persist buyer/supplier role in `profiles` during Auth signup.

## Validation performed
- ZIP archive integrity check passed on the supplied source archive.
- Inline JavaScript syntax check passed with Node.js `--check`.
- Confirmed package root contains `index.html`, `supabase-config.js`, and `assets/`.

## Not yet verified
- Live Supabase email confirmation delivery.
- Live password recovery email delivery and redirect.
- Real buyer/supplier routing against the production Supabase project.
- SMTP deliverability, custom sender-domain authentication, and full end-to-end browser testing.

These require the migration, Supabase Auth URL configuration, and live account tests described in `README-AUTHENTICATION-SETUP.md`.
