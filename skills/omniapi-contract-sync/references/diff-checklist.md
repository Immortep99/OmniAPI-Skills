# What to re-check on every sync

Walk this list against the current OmniAPI source; don't rely on memory of a previous sync.

## Routes (`src/routes/*.ts`, mounted in `src/app.ts`)

- [ ] Every `router.get/post/patch/put/delete(...)` call — path, method.
- [ ] Which middleware guards each route (`requireAuth`, `requireAdmin`, `resolveApp`, `resolveAppBySlug`, `requireRole`, rate limiters) — this determines the auth header a client must send.
- [ ] Request body shape — check the Zod schema each route parses, not just the handler body.
- [ ] Response shape on success and on each distinct error branch.
- [ ] Whether the route exists both globally (`/api/...`) and per-app (`/<slug>/...`), or only one.

## Auth behavior (`src/middleware/auth.ts`, `src/lib/jwt.ts`)

- [ ] JWT claim shape (`sub`, `appId`, `ver`, `twofa`, expiry).
- [ ] Token revocation mechanism (`tokenVersion` comparison) — still present, still same field name?
- [ ] Account-status check (`ACTIVE` vs other statuses) — still enforced live per-request?
- [ ] App-scope binding behavior — does a token from one app still get rejected under another app's path?

## Configuration (`src/config.ts`)

- [ ] Every `process.env.X` read, its default, and any validation/floor applied to it.
- [ ] `RESERVED_SLUGS` list.
- [ ] Default username blocklist contents.

## Cross-cutting (`src/app.ts`)

- [ ] Rate-limit tiers, their windows, and which paths each applies to.
- [ ] Body size limits per route.
- [ ] The root `GET /` endpoint map (OmniAPI's own self-description) — a fast sanity check against a running instance.
- [ ] 404 and 500 handler shape.

## Documentation cross-check

- [ ] `AGENTS.md` "Architektur-Überblick" section — does the file tree it describes still match `src/`?
- [ ] `docs/*.md` — do any of them describe behavior the code no longer has, or vice versa? Per the project's working rule, code wins unless a clearly newer spec says otherwise — flag the conflict either way.
