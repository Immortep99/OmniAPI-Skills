# Any other stack (Python, .NET, Go, Java, mobile, CLI, ...)

OmniAPI is a plain REST/JSON API over HTTPS — no stack-specific SDK exists, so every integration is a hand-written HTTP client. Apply the same shape regardless of language:

1. **One integration module/package**, not scattered HTTP calls: a client (base URL, auth header injection, timeout, JSON error parsing), a config loader (reads from wherever that project already keeps config — env vars, `appsettings.json`, `application.yml`, a `.env`, platform secrets manager), and typed request/response models for only the endpoints actually used (see `../omniapi-contract.md`).
2. **Reuse what's already there**: the project's existing HTTP client library, DI/service-locator pattern, logging framework, and test framework. Don't introduce a second HTTP client or config system just for OmniAPI.
3. **Auth header**: `Authorization: Bearer <jwt>` for user-scoped calls, `X-API-Key: <app key>` for per-app-scoped calls (server-side secret — see `../security-checklist.md`), `X-Admin-Key` for app/user management (server-side only, never in a mobile or desktop client binary).
4. **Native platforms**: use the OS-native secure storage for any token that must persist (Keychain on iOS/macOS, Keystore on Android, DPAPI/Credential Manager on Windows, `libsecret`/keyring on Linux). Never write a JWT or API key to a plaintext file, shared preferences, or app-bundled config.
5. **CLIs and bots**: read `OMNIAPI_BASE_URL` / `OMNIAPI_API_KEY` / `OMNIAPI_ADMIN_KEY` (or that project's established naming convention) from the environment or the OS keyring, never hardcoded or passed as a plaintext CLI argument that ends up in shell history.
6. **Backend services**: this is the most direct case — call OmniAPI server-to-server with whichever HTTP client the service already uses, same error-mapping and retry rules as `../security-checklist.md`.

For anything more specific to a particular framework, apply the same structure described in `node-typescript.md` — the module boundaries (client/config/auth/errors/types/services) are stack-agnostic.
