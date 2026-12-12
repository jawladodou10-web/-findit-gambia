FINDIT GAMBIA — FINAL CONSOLIDATED RELEASE

EXISTING PROJECTS — PRESERVE THEM
GitHub repository: https://github.com/jawladou10-web/-findit-gambia
Live website: https://jawladodou10-web.github.io/-findit-gambia/
Supabase project: https://oxlbtmmthdctmjqkjdom.supabase.co

THIS RELEASE DOES NOT CREATE A NEW REPOSITORY OR SUPABASE PROJECT. It does not intentionally delete or replace existing marketplace data. The browser config uses the existing project URL and publishable key. Never put a service-role key, database password or provider secret in frontend code or GitHub Pages.

GITHUB DEPLOYMENT
1. Download FindIt-Gambia-GitHub-Upload.zip.
2. Upload that ZIP to the root of the existing repository on the branch currently used by GitHub Pages. Commit the ZIP.
3. Confirm the workflow file .github/workflows/unpack-findit-master.yml is present in that branch. If it is not, first upload the extracted .github/workflows/unpack-findit-master.yml file and commit it.
4. In repository Settings > Actions > General, allow workflow read/write contents permission if required.
5. Open Actions > “Unpack FindIt Gambia consolidated release” > Run workflow.
6. Confirm the run succeeds and the extracted index.html is at repository root. The workflow keeps the uploaded ZIP in the repository, excludes it from extraction copying, and commits the extracted website files. It synchronizes with the latest main branch before pushing.
7. Allow GitHub Pages to publish, then visit the existing live URL. Do not create a new repository.

SUPABASE — NO MIGRATIONS IN THIS RELEASE SHOULD BE RUN AUTOMATICALLY
The SQL files are included for reference and audit only. This package cannot inspect the live migration history. Do not run either SQL file merely because it is present. First compare the live Supabase migration history and schema with these files. If a change is genuinely required, obtain a backup, review the exact diff, and apply only the missing change with explicit approval. Do not rerun any previously applied migration.

EDGE FUNCTIONS AND SECRETS
The four Edge Function source folders are included, but ZIP inclusion does not deploy them. Do not redeploy or change secrets unless the live deployed versions have been compared and a specific need is confirmed. If deployment is approved, configure secrets only in Supabase Edge Function secrets. Never expose SUPABASE_SERVICE_ROLE_KEY in frontend files or GitHub.

EMAIL
The package does not configure SMTP. Check the existing Supabase Auth Site URL and Redirect URLs before changing them. Keep the existing production URL: https://jawladodou10-web.github.io/-findit-gambia/ . Production email delivery depends on the configured provider and limits; this release does not prove delivery. Do not disable email confirmation for production.

TESTING LIMITS
Local static checks and syntax checks are included. No live database migration, SMTP delivery, Edge Function deployment, payment transaction, GitHub Actions run or full production browser test is claimed by this package. See docs/RELEASE-AND-TEST-CHECKLIST.md and tests/SMOKE-TESTS.md.
