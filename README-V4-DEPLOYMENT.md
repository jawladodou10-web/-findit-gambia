# FindIt Gambia V4 — Authentication and Navigation Correction

This is a consolidated correction package based on the supplied V3 ZIP. It includes the recovery-flow changes and retains the current mobile navigation and marketplace source files.

## Package filename
`FindIt-Gambia-Authentication-Recovery-and-Navigation-Correction-v4.zip`

## Deployment
- Extract the archive contents into the GitHub Pages repository root.
- Preserve `.github/` workflows.
- Do not replace the existing populated Supabase database with `supabase/schema.sql`.
- Review `RELEASE-AUDIT-AND-TEST-STATUS.md` before deployment.
- Configure the Supabase Auth Site URL and Redirect URLs to the deployed site.
- The SQL role migration is included but must only be applied if not already run.

## Security
`supabase-config.js` contains only the browser-safe project URL and publishable key. Never put a Supabase service-role or secret key in this file or in GitHub Pages.
