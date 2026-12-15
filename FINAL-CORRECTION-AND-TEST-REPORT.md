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
- Company logo upload, product image upload, private Storage signed-URL display and cleanup after partial failures.
- End-to-end order, saved-product, notifications, reviews, complaints and admin workflows.
- Mobile browser testing and live GitHub Pages deployment.

## Important release limitation
This is a corrected source package, not a certified production-complete marketplace. The current V5 application still contains unfinished account/dashboard and product-action workflows. Do not treat every tile or action as operational based on the local syntax checks. Apply the migration only after reviewing it against the live schema and backing up the Supabase project. Do not run `supabase/schema.sql` against the populated production project; it is a foundation schema, not a safe upgrade script.

## Deployment note
Upload/extract the ZIP into the existing GitHub repository while preserving `.github/` and its Pages workflow. Deploy only after the migration has been reviewed and applied in a controlled way.
