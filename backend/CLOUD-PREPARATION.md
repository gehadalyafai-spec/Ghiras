# Cloud preparation — not deployed
The existing wrangler.jsonc stays local. Do not deploy it.
1. Verify the intended Cloudflare account and Workers plan, R2 billing activation and usage controls. Free allowances are not a guarantee of zero charges.
2. Prepare a separate staging D1 database and private R2 bucket. Never enable a public bucket URL. Copy wrangler.cloud.example.jsonc to ignored wrangler.cloud.jsonc and enter actual resource identifiers. No real IDs or secrets belong in Git.
3. Before public routing: protect /admin and /admin/api/* using Access or equivalent edge authorization; configure rate limits and budget notifications, review API abuse and upload concurrency. Keep ADMIN_TOKEN separate from the local token; set it using Wrangler secrets, not plain config or Flutter. The example has no public routes and workers_dev=false. Do not expose until protection is verified.
4. Apply migrations to the intended staging DB using the explicit config and --remote only after reviewing the target. Local D1/R2 data is not transferred automatically. Re-upload authorized content and review it in staging.
5. Verify health, published metadata, ranged audio, download authorization, admin rejection, withdrawal and costs. Only then configure a trusted HTTPS endpoint and build the app with GHIRAS_CATALOG_URL.
References: https://developers.cloudflare.com/workers/wrangler/configuration/ ; https://developers.cloudflare.com/r2/pricing/ ; https://developers.cloudflare.com/workers/platform/pricing/

## Static staging checks (0.27)
From backend run `npm run cloud:check` after creating the ignored wrangler.cloud.jsonc from the example. Use strict JSON (no comments). This script does not contact Cloudflare, deploy, provision, or verify actual access policies. It rejects public routes, preview URLs and local resource identifiers. This is not proof of production readiness.

## Read-only smoke check (0.30)
`npm run catalog:smoke -- https://YOUR-STAGING-HOST` checks health, public data, anonymous admin rejection, audio HEAD and a one-byte range, download policy and optional cover on the first published episode. It never sends admin credentials or changes data. An Access login redirect is reported as a failure for manual review; this check is not a security audit. Use `npm run catalog:smoke` for local Wrangler on 127.0.0.1:8787. Checks require all local migrations, including 0004.
