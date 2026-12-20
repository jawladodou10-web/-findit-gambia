# Role and permission matrix

## Buyer
Purpose: source products and services, compare offers and manage procurement.
- Maintain buyer profile and organisation details.
- Search products and supplier storefronts; save shortlist items.
- Create RFQs with specifications, quantity, destination, deadline and attachments.
- Invite or receive matched supplier responses.
- Receive, compare, clarify, accept or reject quotations.
- Communicate with suppliers in contextual conversations.
- Place orders from accepted quotations, follow fulfilment and confirm delivery.
- Submit reviews, complaints and dispute evidence.
- Manage notifications and account security.

## Supplier
Purpose: present a credible business, win buyer enquiries and fulfil orders.
- Register a supplier account and submit company details and verification documents.
- Maintain company profile, storefront and contacts.
- Create, edit, archive and moderate product listings, images, prices, MOQ, stock and specifications.
- Receive RFQ matches and invitations; ask clarification questions.
- Prepare, revise and submit itemised quotations with validity, delivery and payment terms.
- Manage buyer conversations and enquiries.
- Process accepted quotations and orders; update fulfilment milestones and tracking.
- Choose a membership tier, manage billing and purchase advertising placements.
- Review analytics for storefront views, product interest, leads and campaign performance.

## Administrator
Purpose: operate and govern the marketplace without impersonating buyers or suppliers.
- Manage users, role grants, suspensions and account recovery under audited procedures.
- Review supplier verification and company documents.
- Moderate products, categories, images, prohibited listings and reports.
- Oversee RFQs, quotations, orders, disputes and escalations.
- Configure subscription tiers, entitlements, billing rules and advertising inventory.
- Review payments, invoices, refunds, reconciliation and webhook exceptions.
- Approve advertising creatives and monitor campaign compliance.
- Configure platform settings, notification templates and tax/fee rules.
- Access immutable audit events and operational analytics.

## Security invariants
- A user may hold buyer and supplier capabilities, but each capability is separately granted and checked.
- A user cannot grant themselves administrator privileges.
- Admin operations require server-side authorization; hiding buttons in the browser is not security.
- Suppliers may only modify records belonging to their verified company.
- Buyers may only access their own RFQs, quotes addressed to them, orders and conversations.
- Payment status is changed only by trusted server-side provider verification, never by a browser redirect.
