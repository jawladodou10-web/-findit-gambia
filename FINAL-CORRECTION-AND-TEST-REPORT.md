# FindIt Gambia — V5 correction package report

## Corrections included in this package
- Added missing live-data functions: `refreshLive`, `refreshMyListings`, `mapProduct`, and `mapCompany`.
- Changed initial homepage/catalogue rendering so it does not present the hard-coded sample products and suppliers as live marketplace offers.
- Marketplace catalogue now loads only products with `status = 'published'` and supplier directory loads verified companies.
- Changed product detail lookup to use live marketplace records; company showroom product list is scoped to the selected company.
- Corrected RFQ date mapping: the RFQ date input is now used for `needed_by`; phone/email is no longer passed to a date column.
- Added a private contact table migration so buyer phone/email details are not exposed through the supplier-visible RFQ rows.
- Added `delivery_preference` to RFQs and updated RFQ/Easy Sourcing submission to save it where supplied.
- Removed stale preview-only text from the Easy Sourcing and catalogue areas.
- Added supplier company-logo upload with PNG/JPG/WebP validation, 2 MB limit, preview, saved-logo loading, replacement and removal.
- Added company logo display in verified supplier directory cards using signed URLs.
- Added a dedicated migration for `companies.year_established` and narrowly scoped Storage policies for `company-logos/<user-id>/` objects in the existing private `product-images` bucket.

## Checks performed locally
- ZIP source archive was extracted and inspected.
- JavaScript syntax check (`node --check`) passed after edits.
- Confirmed the required live-data function definitions are present.
- Confirmed the RFQ submission now maps `needed_by` to the date field and stores contact information separately.
- Confirmed the new migration is present and uses `IF NOT EXISTS` for the added column/table.

## Not verified — requires the live Supabase project and deployed site
- Applying the migration to the existing production schema.
- Supabase RLS behaviour for every role and every table, including the new private contact table.
- Real buyer and supplier sign-up, sign-in, role assignment and password recovery.
- Actual RFQ submission, supplier quote submission, buyer quote visibility and messaging.
- Live company-logo upload, replacement/removal, Storage policy behaviour, and logo display in the deployed site.
- Product image upload, private Storage signed-URL display and cleanup after partial failures.
- End-to-end order, saved-product, notifications, reviews, complaints and admin workflows.
- Mobile browser testing and live GitHub Pages deployment.

## Important release limitation
This is a corrected source package, not a certified production-complete marketplace. The current application still contains unfinished account/dashboard and product-action workflows. Supplier Centre statistics remain placeholders; Buyer Centre tiles for quotes, saved products, orders and enquiries are not fully implemented; product-detail enquiry/order actions are not fully wired; supplier RFQ discovery and quotation submission, messaging, order management, reviews, complaints and admin moderation are not complete end-to-end. The product image display path also needs live verification. The company logo addition is implemented in source but not proven against the live Storage policies. Do not treat every tile or action as operational based on the local syntax checks. Apply the migration only after reviewing it against the live schema and backing up the Supabase project. Do not run `supabase/schema.sql` against the populated production project; it is a foundation schema, not a safe upgrade script.

## Deployment note
Upload/extract the ZIP into the existing GitHub repository while preserving `.github/` and its Pages workflow. Deploy only after the migration has been reviewed and applied in a controlled way.


## Company logo feature details
- Supplier Centre now includes a business-logo file input and client-side preview.
- Accepted MIME types: `image/png`, `image/jpeg`, `image/webp`; maximum 2 MiB.
- Objects are stored at `company-logos/<auth.uid()>/<company-id>-<timestamp>.<ext>` inside the existing private `product-images` bucket.
- The object path is saved in `companies.logo_path`; signed URLs are generated for the verified supplier directory.
- Replacing a logo uploads the new object, updates the company row, then attempts to remove the old object. Removing a logo deletes the object and clears `logo_path`.
- Migration `202612160003_company_logo_upload.sql` adds the year field and Storage policies scoped to company-logo paths. Apply only after checking existing Storage policies and confirming the `product-images` bucket exists.
