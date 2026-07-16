# Node/TypeScript target apps

Applies to Express, Fastify, Next.js API routes, NestJS, etc.

## Layout

```
src/integrations/omniapi/
├── client.ts    # thin fetch wrapper: base URL, headers, timeout, JSON parsing
├── config.ts    # reads OMNIAPI_BASE_URL / OMNIAPI_API_KEY / OMNIAPI_ADMIN_KEY from the target's existing config module
├── auth.ts      # login/register/me/refresh-adjacent calls, maps to the target's session model
├── errors.ts    # OmniApiError with a `code`/`status` matching the table in security-checklist.md
├── types.ts     # hand-written types for the request/response shapes actually used (see omniapi-contract.md)
└── services/    # one file per feature area actually used (kv, profile, twofactor, passkey) — don't scaffold ones you don't need
```

## Client

- Use the target's existing HTTP client if it has one (`axios` instance, `ky`, `undici` wrapper). Only add a new dependency if the target has none.
- Always set a timeout (`AbortSignal.timeout(...)` with `fetch`, or the client's native timeout option).
- Parse the `{ error }` body on non-2xx and throw an `OmniApiError`, never let a raw `Response` leak past the integration layer.

## Auth wiring

- Server-rendered app / has its own backend: keep the OmniAPI JWT server-side, issue the target's own session cookie to the browser. This avoids putting the OmniAPI token in client-reachable storage at all.
- Pure SPA with no backend: the SPA itself must call OmniAPI directly; keep the token in memory (a module-level variable or a state store), not `localStorage`, and accept that a refresh clears it — implement a "re-check `/auth/me`" bootstrap on load instead of persisting the raw JWT long-term.
- NestJS: implement as a `OmniApiModule` with a provider wrapping `client.ts`; use Nest's existing `ConfigService` rather than reading `process.env` directly in the integration.

## Testing

- Mock at the HTTP boundary (`msw`, `nock`, or a hand-rolled `fetch` mock) rather than mocking your own client class — this catches drift in how you build headers/bodies.
- If the target already runs a local OmniAPI instance for other integration tests, prefer hitting that over mocking, but never CI against a shared/production instance.
