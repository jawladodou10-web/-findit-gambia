# GitHub setup guide — FindIt Gambia

## Upload the source
1. Open the existing `findit-gambia` repository.
2. Upload the **contents** of this ZIP (not just the ZIP archive) to the repository root.
3. Keep the folders exactly as supplied: `.github/workflows`, `src`, `public`, `migrations`, and `docs`.
4. Commit the files to the `main` branch.

## Important: GitHub is source control, not the application server
This project uses Cloudflare Workers and D1. GitHub stores the code and GitHub Actions can trigger deployment. GitHub Pages cannot run the Worker API or D1 database. Do not use GitHub Pages as the production host for this full-stack application.

## Configure deployment
1. Create/configure the Cloudflare account, Worker and D1 database.
2. Replace the placeholder D1 `database_id` in `wrangler.toml` with the actual ID.
3. Apply the D1 migration to the correct database using the commands in `README.md`.
4. In GitHub, open Settings → Secrets and variables → Actions.
5. Add repository secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.
6. Push to `main` or manually run the `Deploy FindIt Gambia to Cloudflare Workers` workflow in Actions.
7. Check the workflow result and test the deployed service before sharing it publicly.

Never paste tokens or passwords into chat, source files, commits, or screenshots. The deployment workflow will fail until the Cloudflare account, D1 ID and GitHub secrets are configured.

## GitHub Pages
GitHub Pages is not the deployment target for this full-stack project. The `public` directory is served by the Cloudflare Worker through the configured static-assets binding.
