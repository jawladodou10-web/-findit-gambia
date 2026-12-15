# FindIt Gambia — Marketplace Reference-Aligned Preview v3

This release is an expanded front-end prototype. It uses the supplied FindIt Gambia logo and maps the supplied Made-in-China reference screenshots to original FindIt Gambia pages and workflows. It does not copy Made-in-China branding, assets, or proprietary code.

## Reference features addressed
- Marketplace homepage with global product/supplier search and category navigation.
- Product directory with category filters and product detail view.
- Product details with specifications, MOQ, price/enquiry, and shipping/delivery information areas.
- Supplier directory and company showroom preview with catalogue.
- Easy Sourcing and structured RFQ forms.
- Buyer Centre preview for RFQs, quotations, saved products, enquiries and orders.
- Supplier Centre preview for company profile and product catalogue publishing.
- Multi-image product selection in the supplier listing form; preview persists in this browser only.
- Cross-sector category directory (24 sectors), GMD/local location context and responsive layouts.

## Supplier product photos
In this prototype, selecting product images creates a browser-local preview only. In the connected release, the intended flow is: supplier uploads files to a private/publicly-readable Supabase Storage bucket according to moderation status; product metadata and image storage paths are stored in Postgres; published/approved listings are queried into the product directory, category results, search, and supplier showroom. This is not yet connected in this release.

## Important status / limitations
- This is a visual and interaction prototype, not a production-ready marketplace.
- Product and company records are illustrative, not real, verified, or available for purchase.
- Forms show preview confirmations only; they do not submit data to a server.
- Authentication, role/permission enforcement, live RFQ distribution, quotations, messaging, orders, payments, subscriptions, admin moderation and notifications are not connected.
- `supabase/schema.sql` is the earlier starter schema only. It is not a complete production migration for every feature above. Review and extend it, back up the target project, and test policies before running anything against an existing Supabase project.
- No credentials or service-role keys are included. Never expose a Supabase service-role key in browser code.

## Run locally
Open `index.html` in a browser, or run `python3 -m http.server 8000` in this directory and visit `http://localhost:8000`.

## GitHub upload
After design approval, upload the contents of this folder to the repository root so `index.html` is at the root. Back up the current repository first. Do not delete existing repository contents until the deployment plan is verified.

## Supabase next stage
Confirm the correct Supabase project and backup before applying migrations. The next engineering stage is to complete the schema, Storage bucket and object policies, auth/profile triggers, role model, moderation workflow, and integration tests. Use only the project's publishable/anon key in client-side configuration; keep service-role credentials server-side.
