# V9 release status — honest implementation report

## Included in this ZIP
- Preserved the complete V8 source tree and existing static marketplace.
- Added an additive Supabase migration for staff role/permission registry, audit events, supplier billing plans/subscriptions, payment ledger, invoices, refund requests, commission ledger, advertising campaigns, order status events and conversation read-state.
- Enabled RLS on all newly added tables and added participant/staff read policies.
- Revoked direct browser writes to financial truth tables; successful payments must be set by a trusted server after provider verification.
- Added migration and post-migration verification instructions.

## Not represented as complete
This is not yet a fully live monetisation release. There is no selected payment provider, hosted checkout implementation, provider-signed webhook handler, recurring payment runner, automated refund execution, commission payout, PDF invoice delivery or live reconciliation. The package does not claim those operations have been tested. The new schema is the secure foundation for implementing them after provider and server decisions.

The existing V8 Buyer/Supplier/Admin screens are preserved, not falsely represented as fully operational end-to-end. The new `staff_roles` registry is separate from the older profile role display; connecting every admin screen action to this permission system is a required next integration step before granting staff access.

## Data safety
The migration is additive and contains no DROP TABLE, TRUNCATE, DELETE FROM, table rename or bulk data rewrite. Take a backup before applying any database migration. Do not run the starter `supabase/schema.sql` on the populated live project.

## Verification performed for this archive
- ZIP archive integrity check.
- Source tree comparison confirms V8 files are retained, with new migration and guides added.
- SQL was reviewed statically; it has not been executed against the user's live Supabase project. Runtime RLS, schema compatibility and UI flows therefore remain unverified until tested in the project.
