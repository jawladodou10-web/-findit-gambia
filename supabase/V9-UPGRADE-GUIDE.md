# FindIt Gambia V9 — additive upgrade guide

## What this package adds

This release adds a database foundation for supplier subscriptions, advertising campaigns, payment records, invoices, refund requests, commission ledger entries, order status history, message read-state and explicit staff permissions. It preserves the existing V8 marketplace tables and rows. The migration does not drop, truncate, rename or replace existing tables.

## Important implementation boundary

This migration is a **database foundation**, not a claim that money can already be collected. No payment provider has been selected or connected. Until a provider is confirmed for a Gambian merchant and configured with server-side credentials, hosted checkout, signed webhooks, subscription renewals, refund execution and payment reconciliation remain disabled. Do not mark a payment successful from a browser redirect. The `billing_payments` table is protected against direct client writes for this reason.

The current static GitHub Pages site cannot safely hold provider secrets or perform privileged payment transitions. A production payment integration requires a trusted server component (for example, Supabase Edge Functions) with a provider-specific signature verifier, idempotency handling and server-only secrets.

## Before applying

1. Confirm this is the correct Supabase project (`oxlbtmmthdctmjqkjdom`).
2. Create a fresh database backup/export.
3. In Supabase SQL Editor, inspect that the existing `profiles`, `companies`, `orders` and `conversations` tables exist. This migration expects the V8 table names `profiles`, `companies`, `orders` and `conversations`.
4. Apply only `supabase/migrations/202612160004_commerce_billing_admin.sql` after reviewing it. Do **not** run `supabase/schema.sql` over the live database.
5. Run the checks in `V9-POST-MIGRATION-CHECKS.sql`.

If any check fails, stop and retain the error output; do not delete existing tables or try to force the migration.

## Staff and supervisor permissions

No administrator/supervisor is automatically created. This is intentional. The trusted project owner must provision a staff row from the Supabase SQL Editor after verifying the person's auth user UUID. Example (replace the UUID with the intended staff member):

```sql
insert into public.staff_roles(user_id, staff_role, permissions)
values ('00000000-0000-0000-0000-000000000000', 'supervisor', '{}'::jsonb)
on conflict (user_id) do update set staff_role=excluded.staff_role,
 permissions=excluded.permissions, updated_at=now();
```

Supported roles: `owner`, `supervisor`, `moderator`, `finance`, `support`. `owner` receives all checks. Supervisors receive operational permissions listed in the migration. Finance staff receive finance/refund permissions. A staff role is not the same as a public buyer/supplier account role. Never expose a service-role key in HTML or JavaScript.

## Billing lifecycle to finish when provider is selected

- Create a plan in `billing_plans` with an owner-approved amount and currency.
- Trusted server creates a pending `billing_payments` row with a unique idempotency key.
- Server creates hosted checkout with provider; browser receives only the checkout URL.
- Provider webhook signature is verified server-side; duplicate event IDs are idempotently ignored.
- Only verified webhook transitions a payment to `succeeded`, activates a subscription, issues an invoice and writes audit/ledger records.
- Refunds are requested in `refund_requests`; finance approval and provider refund confirmation are separate states.
- Commissions are calculated from an agreed order amount/rate and written to `commission_entries`; corrections use reversal entries.
- Ad campaign can become `active` only after payment and moderation approval.

No rates, plan prices, tax treatment, payment provider, commission percentage or advertising prices have been invented in this package. Configure them only after business decisions and provider checks.

## What is not yet production-enabled

- Hosted checkout, recurring charge execution and provider webhook verification.
- Automated invoice PDF/email delivery and tax configuration.
- Provider-executed refunds, chargeback handling and settlement reconciliation.
- Automated commission collection/payout and ad campaign payment activation.
- End-to-end buyer/supplier order and messaging screens beyond the V8 functionality.

These require a provider choice, trusted server deployment and live test credentials. The new tables are protected so the browser cannot fake a successful payment.
