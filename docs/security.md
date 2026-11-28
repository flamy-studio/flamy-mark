[Русский](ru/security.md) · [Index](README.md)

# Security model

This utility processes user-supplied text without executing it. It has no account authorization, no CSRF/session model, no distributed rate store, and no server-side content antivirus. It must not be described as a confidential document vault.

- Express direct mode trusts no proxy; Compose trusts one hop from internal Nginx. Nginx replaces forwarded client IP. Extra trusted ingress requires explicit real-IP configuration.
- Rate limiting for JSON/text and multipart applies before body parsing to `/api/v1/convert`, `/convert`, `/preview`. Process-local admission limits bound simultaneous HTTP conversions; worker count, queue count/bytes, queue timeout and execution timeout bound queued work. Direct `WORKERS_ENABLED=false` is for trusted diagnostics, not public deployment.
- Joi validates JSON and conversion options. File extension, byte size, field and part limits constrain multipart. Generated UUID filenames live under per-process private temp directories. Cleanup runs after reading and on response finish/close even when validation fails; abrupt process termination may leave files in non-ephemeral direct deployments. Sample Docker `/tmp` is bounded tmpfs.
- Helmet headers are global; CSP remains disabled because existing UI has inline scripts and HTMX fragments. HTTPS/HSTS are the ingress operator's responsibility. Sanitized preview uses Rehype; remote images can load in client browsers. Dynamic responses are `no-store`, referrer policy `no-referrer`, HTMX history snapshots disabled. Browser sessionStorage retains input/form state for language switching; do not promise zero client retention.
- Result UUID is a bearer capability: anyone with a valid unexpired link can retrieve the text. Results may be evicted before TTL, and the sample Redis has AOF/RDB disabled. Custom Redis persistence, backups, browser history, swap, and external logs may retain data. No guarantees of forensic erasure.
- CORS is open by default and exact allowlist optional. CORS is browser policy, not authentication. Server-side rate limiting and request bounds remain necessary.

Before public exposure, resolve dependencies, pass security gates, verify static asset provenance, scan container images, test reverse proxy topology and perform a deployment-specific review. Do not include `.env`, logs, backups or TLS keys in Git.
