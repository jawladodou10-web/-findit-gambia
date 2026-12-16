# FindIt Gambia V6 — Admin Centre and Supabase matching requirements

## Included in this release
- Adds an Administrator Centre to the website navigation/routing for accounts whose trusted `profiles.account_role` is `admin`.
- Adds product moderation queue with approve (`published`) and reject (`rejected`) actions.
- Adds supplier verification queue with verify (`verified`) and reject (`rejected`) actions.
- Adds overview counts for pending products, supplier applications, registered profiles and open RFQs.
- Loads product image records from `product_images` and creates time-limited signed URLs from the private `product-images` bucket for public product cards.
- Preserves the existing V5 website, logo upload, authentication, RFQ, supplier company and product submission code, assets and docs.

## Important security rule
The browser role check is navigation/UI only. It is NOT an authorization boundary. Supabase must deny all admin reads/writes unless the authenticated user is present in the trusted `admin_users` membership table (or an equivalent server-controlled admin-membership mechanism). Ordinary users must not be able to insert/update their own admin membership or promote their own profile role. Enforce this in RLS for every affected table and Storage object. Never expose a service-role key in this static website.

## Supabase work still required before admin actions can work
1. Confirm the live `admin_users` table's exact columns and how its `id` maps to `auth.users.id`.
2. Confirm `profiles.account_role` permits the `admin` value and ensure only trusted administrators can assign it.
3. Add/verify RLS policies for admin SELECT/UPDATE on `products` and `companies`, and admin SELECT on `profiles` and `rfqs` (or adjust the website queries to the final schema).
4. Confirm allowed product statuses include `pending_review`, `published`, and `rejected`.
5. Confirm company verification statuses used by the application, including `unsubmitted`, `pending`, `pending_review`, `submitted`, `verified`, and `rejected`; narrow the queue query to the exact values in the live schema.
6. Confirm authenticated users can SELECT their own `product_images` rows and create signed URLs for their own/private product images; public product cards need a safe policy or server-generated signed URLs. The site currently attempts signed URLs from the browser and will show a text/icon fallback if denied.
7. Test with one buyer, one supplier, one admin and one unauthenticated visitor. Verify a buyer/supplier cannot open the admin route or perform moderation through direct API requests.

## Existing live database preservation
This package does not include a replacement schema and does not run SQL. Do not execute `supabase/schema.sql` over the existing populated project. The live database has additional tables and data; configuration must be additive and based on a fresh inspection of the actual live schema and policies.

## Not represented as completed backend features
The Admin Centre currently provides product review, supplier verification and high-level counts only. User suspension, category/sector CRUD, complaints handling, audit logs, platform settings and admin invitations require separately designed secured database workflows. Buyer/supplier RFQ, quotes, saved items, conversations/messages, orders, notifications and reviews also require table-by-table wiring and RLS verification before being described as operational.
