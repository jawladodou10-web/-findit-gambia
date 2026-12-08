# FindIt Gambia — launch readiness register

This register distinguishes included foundation code from work that must be completed before public commercial launch. A checked-in file or workflow is not proof that a service is configured or operational.

## Included in this repository
- Responsive public marketplace frontend and supplied brand artwork.
- Cloudflare Worker API and D1 schema migration.
- Customer/supplier registration and login with role checks.
- Supplier storefront and product-management API foundations.
- Customer enquiry API foundation.
- Subscription definitions and manual payment-reference review foundation.
- Advertising campaign request and moderation API foundations.
- GitHub Actions source validation and Cloudflare deployment workflow templates.
- Google Search Console verification file supplied for this project; ownership is not verified until Google confirms it.

## Required before deployment
- Create a Cloudflare account and Worker deployment target.
- Create a D1 database; replace the placeholder `database_id` in `wrangler.toml` with the real ID.
- Apply `migrations/0001_initial.sql` to the intended database.
- Create a Cloudflare API token with least-privilege Workers deployment permissions.
- Add GitHub repository Actions secrets named `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.
- Confirm `PUBLIC_BASE_URL` and configure the production domain/route.
- Run the deployment workflow and verify `/api/health` and all public and authenticated routes.

## Not implemented / not production-ready
- Payment-provider checkout, signed webhooks, idempotency, settlement reconciliation and refunds. Current subscription payments are references for manual review only.
- Complete cart, checkout, order creation, order item transactions, fulfilment, delivery/pickup and customer order screens.
- Secure product/business media upload endpoints and image processing. Current product image input is URL-based; R2 is not configured.
- Email/SMS verification, password reset and transactional messaging.
- Login/registration throttling, robust CSRF protection, abuse controls, security headers/CSP and WAF configuration.
- Complete admin user interface and full moderation/reporting/audit workflows.
- Production privacy policy, terms, supplier agreement, ad disclosure, cookie notice, retention and deletion processes reviewed for applicable law.
- Monitoring, alerting, backups, restore drills and incident response.
- Independent security review and end-to-end tests on desktop and low-bandwidth mobile devices.

Do not accept real businesses, sensitive customer data or payments until the relevant items are implemented, configured and tested. Never place API tokens, passwords, private keys or database credentials in GitHub files. Use GitHub Actions secrets for deployment credentials.
