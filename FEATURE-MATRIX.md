# Feature and implementation matrix

Status labels:
- **Implemented in source**: corresponding frontend/backend code is present in this ZIP.
- **Needs live verification**: source is present, but the target Supabase schema, RLS, deployment and real browser flow have not been exercised from this build environment.
- **External dependency / not activated**: requires a provider, credential, policy decision or additional production workflow.

| Area | Current package status | Notes |
|---|---|---|
| Public homepage, navigation and mobile layouts | Implemented in source | Responsive design, hash navigation, product/category/supplier sections. |
| Product search, category and city filters, sorting | Implemented in source | Queries existing `products`, `categories`, `businesses`. |
| Verified supplier public listings | Implemented in source | Product query filters active products and active verified businesses. |
| Private product images | Implemented in source; needs live verification | Uploads to existing private bucket and calls `product-image-url` for short-lived signed URLs. |
| Customer signup/login | Implemented in source; needs live verification | Supabase Auth JS v2. Existing `handle_new_user` trigger remains responsible for profile creation. |
| Profile update | Implemented in source; needs live verification | Uses existing `profiles` table and its RLS. |
| Supplier application | Implemented in source; needs live verification | Additive `supplier_applications` table and secure RPC. |
| Supplier approval to live business profile | Implemented in source; needs live verification | Admin RPC creates/updates `businesses`, sets verified status and supplier profile role, and notifies applicant. A separate admin review RPC handles legacy pending rows already in `businesses`. Existing business protection trigger must be verified on staging. |
| Supplier product CRUD, MOQ, price, stock and specifications | Implemented in source; needs live verification | Uses existing `products`; new specification fields are additive. |
| Customer enquiries | Implemented in source; needs live verification | Uses existing `enquiries`. |
| Supplier quotations | Implemented in source; needs live verification | Uses existing `quotations`; supplier-side create workflow is present. Quote editing/withdrawal UI is not complete. |
| Quote acceptance and order creation | Implemented in source; needs live verification | Acceptance and order creation use server-side SQL RPCs; unique order number generated server-side. |
| Supplier order status progression | Implemented in source; needs live verification | Server-side transition function; order confirmation is tied to payment review. |
| Wishlist | Implemented in source; needs live verification | Uses existing `wishlists` without assuming a composite unique constraint. |
| Notifications | Partially implemented; needs live verification | Trusted backend functions create notifications; customer can mark notifications read. A general notification delivery/push system is not included. |
| Reviews | Implemented in source; needs live verification | Submission RPC checks a delivered order and relies on existing unique order constraint/status moderation. Public review display management still depends on existing policy/UI. |
| Customer support/complaints | Implemented in source; needs live verification | New `support_tickets` table and trusted submit RPC; admin can resolve tickets. Full threaded conversation/SLA tooling is not included. |
| Administrator authorization | Implemented in source; needs live verification | Frontend checks existing `is_admin()`; privileged SQL RPCs check it server-side; Edge Function checks `admin_users` directly. No `app_metadata.platform_admin` dependency. |
| Admin overview and operational queues | Implemented in source; needs live verification | Counts, supplier applications, payments, ads, businesses, products, orders, quotes, support, categories, subscriptions and logs. |
| Admin user suspension/reactivation and admin grants | Implemented in source; needs live verification | `admin-operations` Edge Function; must be deployed and tested with a real admin. |
| Category/subcategory management | Implemented in source; needs live verification | Additive `categories.parent_id`; admin RPC. |
| Platform settings | Implemented in source; needs live verification | Admin RPC supports JSON settings updates. |
| Advertising campaign application and review | Implemented in source; needs live verification | Uses existing `ad_campaigns`; supplier campaign creation validates product ownership; admin approval requires a confirmed campaign payment; public visibility has an additional restrictive verified-business guard. |
| Advertising impression/click counts | Implemented in source; needs live verification | Public browser calls Edge Function; service-role-only atomic deduplication/counter RPC; the Edge Function has no direct dedup-table access. This reduces repeated counting but is not a full bot/fraud detection system. |
| Subscription plans and requests | Implemented in source; needs live verification | New configurable plans/subscriptions; all seeded prices are zero placeholders, not commercial prices. Admin can configure plans and activate requests. |
| Manual payment references | Implemented in source; needs live verification | Order/subscription/ad payment references remain pending until admin review. Amounts are validated against related records. |
| Mobile-money or bank gateway | Not activated | No provider was specified; merchant account, credentials and provider-specific webhook signature validation are required. |
| Payment webhook | Intentionally fail-closed | `payment-webhook` returns 503; it cannot confirm payments. |
| Payment proof file upload | Not included | Existing private product bucket is not reused for financial documents. A separate private payment-proof bucket and policy need design/approval. |
| Refund reconciliation | Partially implemented; needs live verification | Only confirmed payments can be marked refunded. Related orders are cancelled and inventory restored once only before fulfilment; processing/shipped/delivered orders require manual dispute handling. Subscription refunds cancel the related subscription; advertising refunds pause the campaign. The admin interface requires an external refund confirmation/reference before recording the ledger status. This is a reconciliation only: the application does not transfer money or call a bank/mobile-money refund API. |
| Customer account ban UI | Partial | Edge Function can suspend/reactivate by Auth user UUID; admin UI asks for the UUID rather than providing a full searchable customer directory. |
| Full admin permission tiers | Partial | Existing `admin_users` membership is authoritative; current model has no super-admin/role-permission granularity. |
| Full supplier storefront branding | Partial | Business profile text fields are editable; logo upload and storefront theme customization are not complete. |
| Product image management | Partial | New images can be uploaded; UI does not yet offer per-image removal/reordering or comprehensive image gallery management. |
| Full analytics/report exports | Not included | Current dashboards show operational counts and delivered order value, not a full BI/reporting suite. |
| Real-time messaging/chat | Not included | Enquiry and quotation records provide structured communication; no live chat service is integrated. |

## Corrective hardening included in the updated package

- All notification inserts use only the existing allowed types: `enquiry`, `quotation`, `order`, `payment`, `verification`, `account`, `announcement`, `system`.
- Anonymous subscription-plan and campaign policies no longer call the authenticated administrator function. Authenticated administrator visibility remains checked through `is_admin()`.
- New product column grants are explicit; product edit requests no longer include protected `business_id`.
- Edge Function service-role table/column and private Storage permissions are explicit and limited to the functions' required operations.
- Payment refund state changes reconcile the related order/subscription/campaign in the same transaction and do not claim to execute a bank/mobile-money refund.

## Why these additional tables exist

- `supplier_applications`: an application/review lifecycle is not represented by `businesses`, which stores the resulting approved storefront.
- `payment_records`: the supplied 14-table schema has no transaction ledger for multiple references, provider IDs, review status or reconciliation.
- `subscription_plans` and `supplier_subscriptions`: the supplied schema has no plan catalogue or supplier subscription lifecycle.
- `support_tickets`: the supplied schema has no complaints/support case lifecycle.
- `ad_event_dedup`: the existing `ad_campaigns.impressions` and `clicks` counters alone cannot deduplicate browser event submissions safely.

Core product, enquiry, quotation, order, review, wishlist, campaign, notification, profile and business records continue to use the existing tables.
