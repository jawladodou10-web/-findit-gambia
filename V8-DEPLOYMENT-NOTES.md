# V8 deployment notes

The deployable site files are under `v5/`. Upload the ZIP to the repository root and use a workflow that extracts this archive and syncs the contents of `v5/` to the repository root, excluding `.git/` and `.github/`.

ZIP filename: `FindIt-Gambia-V8-Marketplace-Modules.zip`

Do not replace the populated Supabase database with `supabase/schema.sql`. First inspect and reconcile the live schema and RLS policies, then apply reviewed additive migrations.
