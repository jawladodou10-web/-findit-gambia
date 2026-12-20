# Acceptance tests for the full release

## Buyer
- Register and verify email; log in and reset password.
- Search by keyword, category, supplier, price and MOQ.
- Save and remove products/suppliers.
- Submit RFQ with attachment, deadline, quantity and delivery destination.
- Receive matched supplier quotations and compare total cost, lead time, validity and terms.
- Accept one quotation only; reject/withdraw alternatives.
- Create order, track status, confirm delivery, review supplier and open a dispute.

## Supplier
- Apply for supplier access; submit company registration and verification documents.
- Admin approves or rejects with reason; supplier cannot self-verify.
- Create product with multiple images, category, attributes, price, MOQ and stock.
- Product remains pending until moderation; approved product appears publicly.
- Receive RFQ; submit, revise and withdraw quotation within permitted states.
- Message buyer; process accepted order and update fulfilment.
- Subscribe, renew, cancel and confirm entitlements using payment sandbox.
- Buy ad campaign; admin approves creative; campaign starts/stops on schedule and reports results.

## Administrator
- Non-admin cannot access admin API or data even by direct request.
- Admin actions require reason where appropriate and write audit events.
- Verify supplier; moderate listing; manage categories and reports.
- Review payment reconciliation, refunds, subscriptions and advertising.
- Suspend/reactivate user with audit trail.
- Verify role isolation and least-privilege RLS across all tables.

## Cross-role
- Buyer and supplier views show the same underlying RFQ, quote, message and order state as permitted.
- No user can read another user's private documents, messages, RFQs or orders.
- Duplicate webhook delivery does not double-credit payment or duplicate order.
- Invalid or missing provider signature never changes payment/subscription status.
