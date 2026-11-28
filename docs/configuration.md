[Русский](ru/configuration.md) · [Index](README.md)

# Configuration

Copy `.env.example` to `.env`. `dotenv` loads it for direct server startup; Compose substitutes explicitly listed variables into containers. The sample intentionally overrides Redis URL and trust hops. Critical integer values fail at startup if outside bounds. Boolean/perf values retain legacy fallback semantics. The application does not expose arbitrary Compose env overrides automatically.

| Variable | Default | Purpose |
|---|---|---|
| `PORT / NODE_ENV` | 3000 / production (server) | HTTP port / runtime mode |
| `RATE_LIMIT_WINDOW` | 60000 | Window in ms |
| `RATE_LIMIT_MAX / RATE_LIMIT_JSON_MAX` | 100 / fallback 100 (Compose 60) | Text/API limit |
| `RATE_LIMIT_UPLOAD_MAX` | 20 (Compose 10) | Multipart limit |
| `MAX_ACTIVE_REQUESTS` | 4 (1–16) | Concurrent conversion HTTP requests |
| `MAX_FILE_SIZE` | 10485760 | Upload bytes, max 10 MiB |
| `ALLOWED_EXTENSIONS` | .md,.markdown | CSV lowercase extensions |
| `UPLOAD_DIR` | OS temp / flamy-mark-uploads | Private writable temp base |
| `TRUST_PROXY_HOPS` | 0 (Compose 1) | Trusted proxy hops; direct mode 0 |
| `API_CORS_ORIGINS` | empty | CSV exact origins; empty allows all |
| `SITE_URL` | https://example.invalid | Public canonical/OG URL |
| `DEFAULT_LANG` | en | en or ru |
| `WORKERS_ENABLED` | true | Use workers; false for trusted diagnostics only |
| `WORKERS_MAX` | 1–2 automatic (Compose 1) | 1–8 workers; tune RAM |
| `WORKERS_QUEUE_LIMIT` | 8 | Max queued jobs (1–64) |
| `WORKERS_QUEUE_BYTES` | 20971520 | Queued UTF-8 bytes (10–64 MiB) |
| `WORKERS_QUEUE_TIMEOUT_MS` | 5000 | Queue wait deadline |
| `WORKERS_JOB_TIMEOUT_MS` | 20000 | Execution deadline |
| `REDIS_URL` | redis://127.0.0.1:6379 | Redis endpoint; Compose redis:6379 |
| `REDIS_KEY_PREFIX` | flamymark | Key namespace |
| `RESULT_TTL_SECONDS` | 1800 | Retention (1–86400 seconds) |
| `RESULT_PREVIEW_CHARS` | 200000 | Initial preview length |
| `RESULT_LARGE_THRESHOLD_CHARS` | 300000 | Large result threshold |
| `LOG_LEVEL / LOG_DIR` | info / ./logs | Winston level and directory |
| `PERF_LOG_ENABLED / PERF_SAMPLE_RATE` | false / 0.05 | Performance telemetry |
| `PERF_SLOW_CLEAN_MS / PERF_SLOW_JOB_MS` | 250 / 400 | Slow thresholds in ms |
| `HTTP_BIND / HTTP_PORT` | 127.0.0.1 / 8080 | Compose edge publish only |
