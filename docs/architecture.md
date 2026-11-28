[Русский](ru/architecture.md) · [Index](README.md)

# Architecture

```mermaid
flowchart LR
 C[Browser or API client] --> N[Nginx]
 N --> A[Express / EJS]
 A --> W[Worker pool]
 W --> M[Remark and Rehype]
 A --> R[Redis TTL results]
```

- `src/app.coffee`: middleware, HTTP admission, parsers, routes, error handling.
- `src/controllers/`: web and API orchestration; no direct Markdown implementation.
- `src/services/markdownCleaner.coffee`: AST to plain text. `markdownPreview.coffee`: HTML preview.
- `src/services/workerPool.coffee` and `src/workers/`: CPU isolation via `worker_threads`, compiled worker path `dist/workers/markdownWorker.js` relative to project root.
- `src/services/resultStore.coffee`: Redis JSON values with UUIDv4 keys and TTL. API conversion returns directly; only web conversion requires a stored result.
- `views/`, `locales/`, `public/`: EJS HTML, EN/RU translations, local static assets; no SPA build.

Requests pass context, rate and admission limits before body parsing on conversion routes. The worker queue enforces count, UTF-8 byte budget and waiting deadline; active jobs have a separate execution deadline. A timed-out worker is terminated and replaced if the pool is running. This isolates CPU work, not untrusted arbitrary code: no user JavaScript is executed.

Docker uses internal `backend` and separate `edge` networks. Nginx is the only published service. Redis persistence is disabled in the sample. Direct application mode can be used for development. See [security](security.md) for trust boundaries.
