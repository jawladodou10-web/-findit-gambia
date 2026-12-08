# FindIt Gambia 2.0 — production-oriented marketplace foundation

This is an updated Cloudflare Workers + D1 marketplace source package using the supplied FindIt Gambia brand artwork. During review, supplier registration was corrected to persist its generated storefront slug, and the Free-plan fallback was corrected for suppliers without an active paid subscription. It includes a responsive public marketplace, supplier/customer registration, role-aware sessions, supplier storefront profile and product management, enquiry creation, subscription plan definitions, supplier advertising campaign requests, and initial admin overview/moderation APIs.

## Important launch status

This is a substantial working foundation, **not a claim that the marketplace is already production-certified or deployed**. Before accepting real businesses or money, complete the launch checklist below. The payment flow intentionally records payment references for manual administrator verification; it does not pretend that a payment has succeeded. Checkout/order fulfilment, actual file uploads, transactional email/SMS, full admin screens, rate limiting/WAF rules, privacy/terms pages and external payment-provider integration still need configuration/implementation and testing.

## Stack

- Cloudflare Worker for API and static asset delivery
- Cloudflare D1 for relational marketplace data
- Cloudflare R2 planned for product/business media (bucket binding template included)
- Web Crypto PBKDF2 password hashing and SHA-256 hashed session tokens
- HttpOnly, Secure, SameSite=Lax session cookie
- Server-enforced role checks for customer, supplier and admin routes

## GitHub source control and automated deployment

GitHub is used to store and version the source code. This is a full-stack Cloudflare Workers + D1 application; GitHub Pages cannot run its API or database. The `public` folder is served by the Cloudflare Worker through the static-assets binding.

For repository upload and deployment setup, see `GITHUB_SETUP_GUIDE.md`. A GitHub Actions workflow is included at `.github/workflows/deploy-cloudflare.yml`. It deploys on pushes to `main` after the Cloudflare account, D1 database ID, and GitHub Actions secrets are configured. Required repository secrets are `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.

The workflow is a deployment mechanism, not a substitute for configuring Cloudflare resources or completing the production launch checklist. Do not upload credentials to the repository.

## Local development

1. Install Node.js 20+.
2. From this folder run `npm install`.
3. Create a Cloudflare D1 database: `npx wrangler d1 create findit-db`.
4. Put the returned database ID into `wrangler.toml`.
5. Run `npm run db:local`.
6. Run `npm run dev`.

## Cloudflare deployment

1. Create a production D1 database and set its ID in `wrangler.toml`.
2. Run `npm run db:remote` to apply the initial schema and plan seeds.
3. Create an R2 bucket called `findit-media`; add the R2 binding in `wrangler.toml` before implementing/enabling uploads.
4. Set `PUBLIC_BASE_URL` to the final custom domain and configure the domain in Cloudflare.
5. Run `npm run deploy`.
6. Test `/api/health`, registration, login, logout, supplier dashboard, product creation, enquiry flow and admin permissions on the deployed domain.

## Create the first administrator

1. Register a normal account through the website using an email controlled by the platform owner.
2. Find that account's ID in D1:
   `npx wrangler d1 execute findit-db --remote --command="SELECT id,email,role FROM users;"`
3. Promote only the intended owner account:
   `npx wrangler d1 execute findit-db --remote --command="UPDATE users SET role='admin' WHERE email='OWNER_EMAIL_HERE';"`
4. Sign out and sign back in. Never expose the admin account credentials or leave an untrusted account with the admin role.

## Current API surface

Public: `GET /api/health`, `GET /api/plans`, `GET /api/products`, `GET /api/suppliers`, `GET /api/ads/active`.

Authentication: `POST /api/register`, `POST /api/login`, `POST /api/logout`, `GET /api/me`.

Supplier: `GET /api/supplier/dashboard`, `GET|POST /api/supplier/products`, `PATCH|DELETE /api/supplier/products/:id`, `PATCH /api/supplier/profile`, `GET|POST /api/supplier/ads`, `POST /api/supplier/subscription-request`, `GET /api/supplier/inquiries`, `GET /api/supplier/orders`.

Customer: `GET /api/customer/dashboard`, `POST /api/inquiries`.

Admin: `GET /api/admin/overview`, `GET /api/admin/payments`, `PATCH /api/admin/payments/:id`, `PATCH /api/admin/ads/:id`.

## Launch blockers / production checklist

- Confirm subscription prices, plan entitlements, ad inventory, campaign rules and refund policy with the platform owner. Current Dalasi prices are sample defaults in the migration.
- Choose and contract a supported payment provider for The Gambia; implement signed webhook verification, idempotency, reconciliation and refund handling. Do not collect card details in this application.
- Implement R2 upload endpoints with MIME/type/size validation, randomized object keys, authorization and image processing. Until then, product images accept a URL field only.
- Complete supplier order creation, order item transactions, status workflow, customer order screens and delivery/pickup handling.
- Add email/SMS verification, password reset, login throttling, registration throttling, CSRF protection for state-changing cookie-authenticated requests, abuse controls and security headers/CSP.
- Add full admin UI for supplier moderation, subscription/payment review, campaign approval, category management, complaints, reports and audit-log review.
- Add privacy policy, terms of service, supplier agreement, ad disclosure, cookie notice, data-retention and account deletion processes.
- Configure monitoring, alerts, backups, D1 restore procedures and incident response.
- Run independent security review and end-to-end tests on desktop and low-bandwidth mobile devices before opening registration publicly.

## Commercial logic

All supplier tiers have the same core ability to manage their own storefront and products. Plan entitlements change product limits and promotional visibility. Search ranking is a disclosed sponsored/plan-based signal, not a guarantee of sales. Pop-ups are only eligible for plans that include them and should be frequency-capped and clearly labelled as sponsored. Administrators retain moderation and platform governance authority; they do not need to manage suppliers' daily product edits.


## Launch readiness register

See `docs/LAUNCH_READINESS.md` for a clear list of included components, deployment prerequisites, and functionality that remains unimplemented or requires production testing.
