# Supabase setup — FindIt Gambia v2

**Do not run this SQL in an existing production project until the project is confirmed and a backup is taken.** The SQL is an initial foundation, not a final production security audit.

## Included database foundation
- Profiles linked to Supabase Auth users
- 24 business sectors
- Company storefront records and verification status
- Product listings and multiple product-image records
- Buyer RFQs and supplier quotations
- Saved products, conversations and messages
- Starter indexes and Row Level Security policies

## Setup sequence (after ZIP approval)
1. Open the correct Supabase project and confirm its project URL/ID.
2. Export/backup the database before any changes.
3. Review `schema.sql`; run it in SQL Editor only after confirming the target project is safe.
4. In Storage, create a bucket named `product-images`. Decide public vs private image delivery before setting policies. Public read can be appropriate for approved catalogue photos, but upload/update/delete must be restricted to the owning supplier. Do not enable unrestricted uploads.
5. Configure Auth providers, Site URL and allowed redirect URLs for the final GitHub Pages/custom domain.
6. Add only the project URL and anon/publishable key to the browser app. Never expose the service-role key.
7. Test with separate buyer, supplier and administrator accounts. Test cross-account reads/writes and unauthorised uploads.

## Image display behaviour
After integration, a supplier creates a product record and uploads one or more image files to Storage. The app stores the returned Storage path in `product_images`. The product directory queries published products and their image paths, then renders the first image as the product card photo. Additional images can appear in the product detail gallery. The static preview does not yet perform this Supabase upload; its supplier upload form is a local-browser demonstration only.

## Not yet included / requires later implementation
- Full auth screens and role onboarding
- Storage policies and upload integration
- Admin role and moderation workflow
- Subscription billing and payment provider integration
- Order, delivery, dispute and refund workflows
- Email/SMS notifications
- Production-grade audit logging, rate limits and security review
