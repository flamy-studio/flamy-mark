[Русский](ru/development.md) · [Index](README.md)

# Development and testing

```bash
npm ci --ignore-scripts
npm test
npm audit --omit=dev
npm audit
```

`npm test`, `test:unit`, `test:integration` compile CoffeeScript and minify CSS first; tests run with two workers and stop the pool explicitly. `npm run build` writes `dist/` and `public/css/custom.min.css`. `npm start` runs compiled server, `npm run dev` watches source, `npm run lint` is a compiler check (not a style linter), `npm run clean` removes dist. `npm run perf:bench` is a synthetic cleaner/worker benchmark (`PERF_LOOPS`, `PERF_BLOCKS`). Run commands at repository root.

Tests cover cleaner options, worker lifecycle and concurrent outputs, JSON/multipart, locale rendering, malformed input, upload cleanup, preview sanitization and health/readiness. CI runs Node 22 and 24 plus a Compose job exercising actual Nginx/app/Redis and result expiry. See `.github/workflows/ci.yml`. `tests/compose-smoke.py` expects `HTTP_PORT` and a short `RESULT_TTL_SECONDS` for expiry testing. Use an isolated stack, not production.

Keep the existing CoffeeScript/Express major lines unless an advisory or specific incompatibility requires migration. npm lockfile is authoritative. Prefer targeted non-breaking dependency updates; no `npm audit fix --force`. Check vendored browser assets separately. CI gates production npm Moderate+ and full npm High+. The Docker job scans all three built runtime images with Trivy on main pushes and manual runs (not pull requests) and blocks High/Critical findings. Review residual lower advisories and rebuild with fresh base images before deployment. Dependabot proposes non-major version updates; security alerts still require review.

Local and Linux Node.js 22/24 tests and both dependency security gates passed on the updated graph. Compose acceptance and runtime dependency isolation also passed. See [audit](audit.md).
