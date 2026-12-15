# FindIt Gambia — company logo correction and deployment notes

## What was added
The Supplier Centre company profile now supports a business logo: PNG/JPG/WebP, up to 2 MiB, preview, upload, replacement and removal. The saved object path is stored in `companies.logo_path`. Verified supplier directory cards and the public showroom display the company logo using signed URLs.

## Required migration
Review and apply `supabase/migrations/202612160003_company_logo_upload.sql` only after checking the existing Supabase schema, `product-images` bucket and current `storage.objects` policies. The migration assumes the existing private `product-images` bucket is already present. It does not create or change bucket privacy. The policy scope is restricted to `company-logos/<authenticated-user-id>/` objects.

The earlier RFQ migration `202612160002_rfq_contact_and_delivery.sql` is also included. Do not run `supabase/schema.sql` against the populated production project.

## Important release status
This is a source correction package, not a fully certified production marketplace. Dashboard quotations/orders/messages, complete supplier RFQ response workflows, product detail enquiry/order actions, admin moderation, notifications and other account workflows remain incomplete or require live testing. The logo feature has passed static source checks only; actual Supabase Storage policies and upload/remove operations must be tested in the deployed project.

## GitHub deployment
The ZIP contains the `v5/` directory expected by the existing `deploy-findit-corrected.yml` workflow. Upload the ZIP to the repository root using the exact filename referenced by that workflow. The workflow deploys website files only; it does not apply SQL migrations.
