# Security review — 2026-10-12

## Boundaries

- Sites dispatch owns hosted sign-in, session cookies, and verified request identity. The app uses `getChatGPTUser()` server-side and stores only the site-scoped ID. Production must stay behind Sites dispatch; exposing the raw Worker with caller-controlled identity headers would break this boundary.
- D1 reads, updates, exports and deletes bind the authenticated owner's ID. Request bodies cannot select an owner. SQL parameters are bound, inputs are allowlisted, records are recomputed server-side, and error details are suppressed.
- JSON writes require the exact same Origin and have a streamed 64 KiB cap. D1 holds per-user request counters; computation and storage counts are bounded. Authentication endpoints remain platform-owned.
- Root HTML is generic. API responses use `private, no-store`. No analytics, third-party client resources, uploaded files, key collection, live data fetches, trade execution, arbitrary URL fetching or HTML submission exists.
- The Worker accepts only the app's explicit routes and rejects RSC/Server Action headers and unneeded image/proxy routes. The app uses plain HTML, external JS/CSS and a restrictive CSP.
- PWA caches only its offline help page and icons. It never caches API/auth responses, reports or settings. Browser history restoration reloads session state. Downloaded exports are user-managed files.

## Dependency audit

The original starter audit had 30 findings, including one critical. Updated Next 16.4.0, React/React DOM/RSC 19.3.0, Vinext 1.1.0, Vite 8.3.4, Cloudflare plugin 1.63.1, Wrangler 4.149.0 and sharp 0.35.5 after checking upstream releases and peers. Applied compatible transitive patches after an audit dry run. No forced upgrades/downgrades or dependency lifecycle scripts were run.

The remaining audit reports **15 findings (8 high, 7 moderate), no critical**. These are retained with the following reachability assessment, not declared resolved:

| Dependency chain | Reachability and mitigation | Follow-up |
| --- | --- | --- |
| braces → micromatch/fast-glob → ESLint and Vinext build plugins | Deep glob-pattern recursion affects build/lint paths. The app accepts no glob patterns, project uploads or user-supplied builds. These tools consume the reviewed checkout, not visitor input. Audit proposes breaking framework/linter downgrades; do not apply blindly. | Recheck compatible upstream fixes by 2026-10-19 and before adding user-controlled file/glob features. |
| drizzle-kit → esbuild-kit → old esbuild | Development server advisory in migration tooling. Only schema generation is used; esbuild's standalone development server is never started or exposed. Production Worker has no Drizzle Kit. | Recheck Drizzle Kit updates by 2026-10-19. |
| fflate → satori → @vercel/og | Malformed ZIP/font processing in OG image generation. This application has no OG generation, uploaded fonts/images or archive processing; unknown/image-proxy routes are rejected before framework dispatch. Icons are prebuilt from the project's own SVG. | Recheck compatible packages by 2026-10-19 and before enabling image/font processing. |

An audit is a known-advisory scan, not proof of complete security. Read the latest audit before every future release. The review dates above are maintenance targets; no recurring automation is configured.

## Tests and limits

`tests/core.test.mjs` uses real SQLite and tests owner isolation, forged owner/result payloads, IDOR reads/deletes, consent, CSRF, validation, body size, persistent rate limits, data erasure/export, record limits and model parity. Local mock identities are not evidence of end-to-end production authentication. Hosted sign-in, account recovery and infrastructure backups are provided by Sites/OpenAI/Cloudflare. The app is not end-to-end encrypted; operators and the hosting platform retain administrative capabilities.
