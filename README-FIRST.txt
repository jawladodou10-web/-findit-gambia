FINDIT GAMBIA — WEBSITE RELEASE CANDIDATE

Brand:
FindIt Gambia
Tagline: Your Needs. Our Search. Your Best Deal.
Currency: Gambian Dalasi (GMD / D)

CURRENT PACKAGE
- index.html: marketplace homepage and SEO metadata
- styles.css: responsive presentation
- app.js: Supabase browser client, initial public reads, basic email/password auth scaffolding
- robots.txt and sitemap.xml: basic search-engine discovery
- GOOGLE-SEARCH-CONSOLE-SETUP.txt: exact next steps for Google verification
- SUPABASE-SETUP.txt: Supabase configuration and limitations

IMPORTANT STATUS
This is a release candidate / development foundation, NOT a completed production marketplace.
Do not advertise it as fully operational yet. The public UI and first-stage data/auth scaffolding are present, but supplier onboarding, product CRUD, secure private-image delivery, enquiries, quotations, orders, payment processing, reviews, wishlists, notifications, advertising operations, subscriptions, and full admin tools still need implementation and end-to-end testing.

BEFORE UPLOADING
1. Keep a backup of your current GitHub repository files.
2. Extract this ZIP.
3. Upload the contents of the extracted folder (not the ZIP file) to the repository root.
4. Required first-stage files: index.html, styles.css, app.js, robots.txt, sitemap.xml.
5. Commit changes and wait for GitHub Pages deployment to finish.
6. Check the published website on phone and desktop.

GOOGLE SEARCH CONSOLE
Search Console is NOT verified yet. The meta tag contains a placeholder because Google must issue a unique verification token for your property. Follow GOOGLE-SEARCH-CONSOLE-SETUP.txt after publishing. Do not press Verify until the exact token has been inserted and the updated page is live.

SUPABASE
Follow SUPABASE-SETUP.txt. Use only the public anon/publishable key in browser code. Never expose service_role, secret keys, database password, or privileged credentials in GitHub.

Do not upload private credentials, .env files, database passwords, or service-role keys.
