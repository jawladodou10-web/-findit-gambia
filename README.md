# FindIt Gambia — B2B Marketplace Platform

This package is a structured, interactive **front-end milestone** for a role-based B2B marketplace. It includes distinct Buyer, Supplier and Administrator workspaces, a local demo data layer, supplier membership and advertising concepts, and a proposed Supabase schema.

## Start the demo
1. Extract the ZIP.
2. Open `index.html` in a modern browser, or serve this folder using a local static web server.
3. Use **View workspace** in the left navigation to switch between Buyer Centre, Supplier Centre and Admin Centre.
4. Use the side navigation to explore each role's areas.

No login or payment is performed in this local demo. Demo actions are clearly labelled and do not contact Supabase.

## Important implementation status
This milestone demonstrates navigation, role separation, screen structure, and local interactions. It is **not yet a production-ready marketplace**. Live authentication, persistent database operations, storage uploads, secure RFQ/quotation/order workflows, payment collection, webhooks, email delivery, and admin authorization require the backend integration and testing described in `docs/IMPLEMENTATION-STATUS.md`.

## Existing FindIt Supabase project
Do not run the included schema against the existing production project. It is a proposed reference schema for a new environment and is not a compatibility migration. Preserve existing records. Review `docs/EXISTING-SUPABASE-SAFETY.md` before any database changes.
