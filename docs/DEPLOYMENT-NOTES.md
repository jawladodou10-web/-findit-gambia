# Deployment notes

This milestone is a static front-end demo. It can be previewed locally or deployed as a static site, but public deployment does not make its demo actions real or secure.

For a production release, choose and configure:
- Supabase staging and production environments.
- Authentication redirect URLs and email templates.
- Private Storage buckets and access policies.
- Server-side Edge Functions and secrets.
- Payment provider that supports merchant onboarding and settlement in The Gambia.
- Email/SMS delivery provider.
- Domain, HTTPS, monitoring, backups and incident response.

Do not deploy service-role credentials to GitHub Pages. Do not enable admin UI access by a query-string or local browser setting.
