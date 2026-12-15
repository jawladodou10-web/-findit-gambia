# FindIt Gambia Authentication Changelog — V5

## V5 corrections
- Added accessible show/hide eye controls to every password input (registration, sign-in, new password, and confirmation).
- Password visibility toggles preserve masked input by default and expose accessible labels and pressed state.
- Auth callback handling no longer redirects to Buyer Centre or Supplier Centre merely because Supabase emits a SIGNED_IN event.
- PASSWORD_RECOVERY events explicitly activate the reset form, even when the callback marker is not present in the URL.
- Recovery callback markers in query/hash are recognized; reset mode suppresses dashboard routing.
- The reset form continues to require matching passwords (minimum 10 characters), updates via Supabase Auth, signs out the local recovery session, and requests a fresh login.

## Important
Live email delivery, redirect allow-list configuration, and end-to-end recovery must still be tested in the user's Supabase project. This package does not change database schema or SMTP settings.
