# FindIt Gambia Authentication and Mobile Navigation Correction V3

This package carries forward the V2 password-recovery handling and adds a responsive mobile account menu.

## Changes
- Retains buyer and supplier signup role metadata and role-aware sign-in routing.
- Retains the Forgot Password email request and dedicated password-update form.
- Retains recovery callback detection and prevents ordinary dashboard redirection while recovery is active.
- Adds a three-line hamburger button in the mobile header.
- Moves mobile account actions into a slide-out menu instead of displaying them permanently above the search bar.
- Shows role-appropriate Buyer Centre or Supplier Centre links for signed-in accounts.
- Keeps desktop account navigation visible and horizontal.
- Adds menu close behavior, backdrop, and accessible expanded/hidden state attributes.

## Verification limits
Static JavaScript syntax and ZIP integrity can be checked locally. Live Supabase email delivery, recovery-link redirects, database permissions, and mobile behavior still require testing on the deployed site. This package does not execute SQL.
