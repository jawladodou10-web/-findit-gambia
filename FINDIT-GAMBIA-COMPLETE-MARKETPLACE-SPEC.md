# FindIt Gambia — Complete Marketplace Product Specification

This document is the acceptance specification for the full commercial release. It describes the required connected product, not a claim that every item is already live. The supplied V6 website is the starting source; the outstanding backend work must be completed and verified against the existing Supabase project before production launch.

## Marketplace model
A multi-sector B2B marketplace connecting Gambian and international buyers with suppliers. Core journey: discover supplier/product → submit enquiry or RFQ → supplier responds with quotation → buyer compares offers → order/payment/fulfilment → review or dispute. Suppliers manage company storefronts and listings. Administrators govern trust, content, transactions and revenue.

## Buyer Centre
- Account registration, login, password recovery, buyer profile and contact preferences.
- Product search, sector/category navigation, filters, sorting, product details, supplier storefronts and verification status.
- Enquiry basket, direct product enquiry and supplier contact workflow.
- RFQ creation, private buyer contact details, RFQ status and supplier responses.
- Quote inbox, side-by-side quote comparison, accept/decline and quote expiry.
- Saved products and suppliers; recently viewed products.
- Order creation, order history, status timeline, delivery details and cancellation/refund request workflow.
- Conversations/messages, unread counts and notifications.
- Reviews after eligible completed orders; complaints/disputes and support history.

## Supplier Centre
- Supplier registration and company onboarding; one or more authorised company users in a future membership phase.
- Company profile, logo, cover, location, sector, business description and verification documents.
- Storefront with published products and company contact/enquiry entry points.
- Product create/edit/archive, multiple images, specifications, variants where supported, price range, currency, MOQ/unit, availability and lead time.
- Product moderation state and rejection feedback.
- RFQ inbox and eligibility/sector matching; enquiry inbox and conversations.
- Quote creation, revision, validity, terms, delivery and payment terms.
- Order acceptance, fulfilment/status updates and customer communications.
- Membership plan, usage/lead allowance, invoices, payment history, renewal/cancellation and promotion purchases.
- Performance analytics: views, enquiries, RFQs, conversion and campaign results.

## Administrator Centre
- Privileged administrator access provisioned only by a trusted owner process; no public admin signup and no client-side role check as security.
- Dashboard metrics for users, suppliers, verification queue, product queue, RFQs, orders, disputes and revenue.
- Supplier verification review, document review, approve/reject/suspend with reason and audit record.
- Product moderation, category/sector taxonomy management and featured placement controls.
- User/company account status controls with reason, history and appeal/support process.
- RFQ, quotation, order, payment/refund and dispute oversight.
- Subscription plans, entitlements, promotion products, commissions, advertising inventory and payment reconciliation.
- Advertising review, scheduling, billing status and performance reporting.
- Platform settings, supported currencies/payment providers, fee rules, email templates and operational notices.
- Immutable audit events for privileged actions; least-privilege admin roles (owner, moderator, finance/support) recommended.

## Public marketplace and sourcing
- Responsive home page, global product/supplier search, browse-by-sector, featured products/suppliers and verified supplier signals.
- Product and supplier directories with filters and pagination.
- Easy Sourcing/RFQ entry points, sourcing request detail and supplier response journey.
- SEO metadata, accessible forms, empty/loading/error states and clear trust/safety information.
- Mobile-first layout and usable image upload from iOS Photo Library, Camera and Files.

## Quality and launch acceptance
- Every visible action must either work end-to-end or be clearly marked unavailable; no fake success messages or demo-only production controls.
- RLS and Storage policies must enforce ownership and admin membership independently of UI navigation.
- Test buyer, supplier, admin and anonymous roles; test direct API access as well as UI.
- Test upload, signed/public image delivery, product moderation, RFQ/quote, messaging, order, payment webhook, refund and audit trail.
- Test duplicate submissions, network errors, expired sessions, mobile layout, accessibility and backup/restore.
- Never deploy service-role credentials to the browser.
