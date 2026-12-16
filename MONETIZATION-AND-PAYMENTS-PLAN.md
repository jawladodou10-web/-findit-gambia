# FindIt Gambia — Monetisation and Payments Plan

## Revenue streams to support
1. Supplier membership subscriptions (Free, Starter, Growth, Premium/Enterprise), billed monthly or annually.
2. Featured product placements (fixed campaign duration and sector/category targeting).
3. Featured supplier storefronts and sponsored directory placement.
4. Advertising inventory (homepage banners, sector placements and sponsored search positions).
5. Lead credits or tier-based RFQ/enquiry allowances, with transparent eligibility and no sale of private buyer contact details without consent.
6. Marketplace transaction commission on eligible orders, with configurable rate, cap, exclusions and clear disclosure before checkout.
7. Optional assisted sourcing/procurement service fees.
8. Optional verification/document processing fee only for an additional service; payment must never guarantee verification approval.

## Suggested initial plans (configuration proposals, not published prices)
- Free: basic storefront, limited active listings, standard enquiries.
- Starter: more listings, basic analytics and monthly lead allowance.
- Growth: higher listing/lead limits, promotional credits and enhanced analytics.
- Premium: highest limits, priority support and campaign tools.
Prices, quotas, commission and tax treatment must be set by the platform owner after local market research. Do not hard-code unapproved prices.

## Required billing lifecycle
Plan catalogue → supplier selects plan → checkout with supported provider → verified server-side payment webhook → subscription activation → entitlement checks → renewal reminders → renewal/payment retry → grace period → expiry/downgrade. Record provider references and idempotency keys. Never mark a payment paid from a browser redirect alone.

## Payment-provider selection gate
Before integrating, verify provider onboarding eligibility for a Gambian business, supported payout/settlement country, GMD and foreign-currency support, cards/mobile money/bank methods, fees, refunds, recurring billing, webhook signatures, chargebacks and KYC requirements. Use a provider-approved hosted checkout or tokenized flow. Do not store card numbers or CVV.

## Core data concepts
- subscription_plans: plan key, display name, billing interval, price, currency, entitlements, active flag.
- company_subscriptions: company, plan, status, period start/end, provider subscription reference.
- payment_transactions: payer, company/order/subscription reference, amount, currency, status, provider, provider reference, idempotency key and timestamps.
- invoices: invoice number, line items, tax, total, currency, due/paid status and document reference.
- promotion_campaigns: company, placement, product/storefront, start/end, budget, status and moderation state.
- ad_campaigns: advertiser, inventory placement, schedule, budget, creative, click/view metrics and approval status.
- commission_rules and commission_ledger: order, rate, gross, fee, net, reversal/refund and settlement state.
- lead_credit_ledger: company, credit change, reason, RFQ/enquiry reference and expiry.

## Financial controls
- Store money as integer minor units or numeric decimal with explicit currency; never use floating point for authoritative totals.
- Verify payment webhooks server-side; enforce idempotency; reconcile provider settlements.
- Keep immutable transaction/commission ledger entries; corrections use reversals, not destructive edits.
- Separate platform revenue from supplier sales proceeds. Define who is merchant of record and who bears refunds/chargebacks before enabling transactions.
- Show fees, taxes, cancellation/refund rules and supplier plan limits before purchase.
- Admin finance permissions must be separate from moderation permissions where possible.

## Important status
V6 does not yet implement live checkout, recurring subscriptions, webhooks, invoices, commission settlement or ad billing. This plan defines the required system; provider choice and secure server-side integration are prerequisites.
