# Existing Supabase project — do not reset

The current FindIt Gambia Supabase project contains existing user and business data. This package's SQL is a reference schema, not an approved migration for that live database.

Before integration:
1. Take a verified database backup and export schema metadata.
2. Inspect the existing tables, columns, constraints, RLS policies, triggers, storage buckets and Edge Functions.
3. Map existing entities to the target domain model. Preserve current profile, business, product and customer records.
4. Write additive, idempotent migrations only. Avoid `DROP`, `TRUNCATE`, destructive renames, blanket policy removal or replacing existing triggers without a reviewed plan.
5. Test migrations on a separate staging project restored from a backup.
6. Validate registration, existing logins, business ownership, product image access and current pending products.
7. Obtain explicit approval before applying production SQL.

Do not paste service-role keys into browser JavaScript or commit secrets to GitHub. Use GitHub Actions secrets or Supabase function secrets for server-side credentials.
