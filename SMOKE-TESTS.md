# FindIt Gambia smoke tests

Run these only on staging or with test accounts and test data. Never use real payments for a smoke test.

## A. Public visitor

- [ ] Open the GitHub Pages URL on iPhone Safari and desktop browser.
- [ ] Homepage, navigation, categories and supplier directory load.
- [ ] Search by product name, category, city and sort order.
- [ ] Only active products from active verified businesses appear.
- [ ] Open a product detail and verify MOQ, price, supplier and specifications.
- [ ] Signed product images load while the bucket remains private.
- [ ] Sponsored campaign only appears while approved, in date range and supplier verified/active.
- [ ] Repeated impression/click requests do not inflate counters more than dedup policy allows.

## B. Customer

- [ ] Register a customer account; verify email if enabled.
- [ ] Confirm `handle_new_user` creates one `profiles` row.
- [ ] Sign in and update profile.
- [ ] Add a product to wishlist; duplicate add is handled safely.
- [ ] Send an enquiry to a supplier.
- [ ] Confirm supplier sees only enquiries for their business.
- [ ] Receive multiple supplier quotations and compare prices/terms.
- [ ] Accept a pending, unexpired quote.
- [ ] Confirm order is created with a server-generated unique `FG-...` order number and correct arithmetic.
- [ ] Submit a payment reference with the exact amount; verify status stays pending.
- [ ] Confirm no customer/browser action can mark payment confirmed.
- [ ] Confirm admin payment verification changes the order to confirmed.
- [ ] Supplier progresses order confirmed → processing → shipped → delivered.
- [ ] Confirm customer can review delivered order only and only once.
- [ ] Submit support ticket and see its status.
- [ ] Mark notification read.

## C. Supplier

- [ ] Register/sign in as a supplier applicant.
- [ ] Submit business application; status is pending.
- [ ] Before approval, verify supplier cannot publish products or manage another business.
- [ ] Admin approves; confirm a real row appears in existing `businesses` with owner ID matching applicant and verified status.
- [ ] Supplier dashboard becomes available after refresh/sign-in.
- [ ] Create product with price, MOQ, stock, category and JSON specifications.
- [ ] Upload JPEG, PNG and WebP images under 5 MB.
- [ ] Confirm oversize/unsupported files are rejected.
- [ ] Edit product and stock; deactivate/reactivate own product.
- [ ] Verify another supplier cannot read/update/delete this supplier's private records.
- [ ] Reply to enquiry with quotation.
- [ ] Update order through allowed status transitions only.
- [ ] Submit ad campaign; verify pending until admin approval.
- [ ] Submit subscription request and payment reference if plan price is configured.

## D. Administrator

- [ ] Use an account whose UUID exists in `public.admin_users`.
- [ ] Verify profile role `admin` without an `admin_users` row does NOT grant access.
- [ ] Verify non-admin cannot call privileged SQL RPCs or Edge Function operations.
- [ ] Review/approve/reject supplier application; verify business row is created/updated and notification/audit log written.
- [ ] Suspend/reactivate a test Auth user.
- [ ] Grant/revoke administrator access for a test user; ensure last admin cannot be removed.
- [ ] Approve/reject advertising campaign.
- [ ] Review payment only after independently verifying test funds in a sandbox/manual test.
- [ ] Configure subscription plan price and activate/expire a subscription.
- [ ] Add/edit categories and subcategories.
- [ ] Update a platform setting.
- [ ] Resolve support ticket.
- [ ] Review orders, quotations, products, businesses and activity logs.

## E. Security negatives

- [ ] Customer cannot read another customer's enquiries, orders, notifications, payment records or support tickets.
- [ ] Supplier cannot access another supplier's products, enquiries, campaigns or subscriptions.
- [ ] Unverified supplier cannot publish products or submit campaigns.
- [ ] User cannot alter business owner, verification status, active status or product featured fields through browser requests.
- [ ] Browser cannot directly insert/update payment confirmation status.
- [ ] Browser cannot directly increment ad_campaigns.impressions/clicks.
- [ ] Public image signing fails for unlisted paths, inactive products and unverified/inactive suppliers.
- [ ] Fake profile metadata/account_role cannot grant administrator privileges.
- [ ] A review for a non-delivered or another customer's order is rejected.

Record each test as PASS/FAIL with date, account type and relevant Supabase log/error. Do not mark a test passed solely because the UI displayed a toast.

## Corrective security checks for the updated master ZIP

- [ ] Confirm every notification created by SQL uses only: `enquiry`, `quotation`, `order`, `payment`, `verification`, `account`, `announcement`, `system`.
- [ ] As anonymous user, read active subscription plans; confirm the query does not depend on `is_admin()` and inactive plans are not exposed.
- [ ] As anonymous user, read approved campaign listings; confirm campaigns from inactive/unverified businesses are not visible.
- [ ] As authenticated admin, confirm the existing `is_admin()`/`admin_users` path still permits appropriate campaign oversight.
- [ ] As verified supplier, insert and edit product `specifications` and `sku`; confirm product edit requests do not send `business_id` and cannot change ownership.
- [ ] Confirm anon/authenticated roles cannot read, insert or modify `ad_event_dedup` directly.
- [ ] Invoke `ad-event` repeatedly within the same 10-minute campaign/event/browser bucket; confirm only one counter increment occurs. Confirm the atomic RPC is executable only by service_role.
- [ ] Confirm product-image-url can create a short-lived signed URL for an eligible product image from the private `product-images` bucket, but not for an unlisted path or ineligible supplier.
- [ ] Confirm service_role can perform only the specific admin-operation, campaign/product-read, and private Storage operations required by the Edge Functions.
- [ ] Test payment refund reconciliation for a confirmed pending/confirmed order: order becomes cancelled and stock is restored exactly once.
- [ ] Test refund on an already-cancelled order: stock is not restored a second time.
- [ ] Test refund on processing/shipped/delivered order: operation is rejected and payment remains confirmed.
- [ ] Test subscription refund: related subscription becomes cancelled.
- [ ] Test advertising refund: related campaign becomes paused.
- [ ] Confirm the `refunded` status is recorded only after an actual external refund is completed and independently verified; no gateway or money transfer is provided by this package.
