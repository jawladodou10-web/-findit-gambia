# FindIt Gambia — Connected Stage 1

This package connects the V3 front end to the existing Supabase foundation. It does not run or change SQL.

## Before deployment
1. The supplied Project URL and publishable key are already configured in `supabase-config.js`.
2. Do not replace the publishable key with a secret/service-role key.
3. Upload the contents of this folder to the root of a test branch or a backed-up GitHub repository.

## Connected in this milestone
- Supabase email/password signup and sign-in; profile role/name update.
- Supplier company create/update.
- Supplier product records saved as `pending_review`.
- Up to four image uploads per product to the existing private `product-images` bucket, using `<company-id>/<product-id>/<filename>`; image metadata stored in `product_images`.
- Public reads of published products, verified companies and active sectors.
- Buyer RFQ/Easy Sourcing submissions.
- Supplier's own product list.

## Important current limitations
- New products are deliberately `pending_review`; this app does not grant approval or bypass moderation.
- The bucket is private. Uploaded images are stored securely, but this first milestone does not expose them as public catalogue images. Public image delivery requires a separately reviewed public-media design or signed-URL service.
- Supplier registration creates an account; company profile is a separate step in Supplier Centre.
- Email confirmation settings are controlled by Supabase Auth. If confirmation is enabled, users must confirm their email before signing in.
- Quotes, messages, orders, payments, memberships, complaints, reviews, notifications and admin tools are not yet wired into the interface.
- Test with a new buyer account and a new supplier account before replacing the live site.

## Deployment
This is a static site for GitHub Pages. Keep `index.html`, `supabase-config.js`, and the `assets` folder at the repository root.
