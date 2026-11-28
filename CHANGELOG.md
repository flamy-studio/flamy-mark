# Changelog

## 0.9.0 — candidate

- Preserved CoffeeScript / Express / EJS / HTMX architecture and Markdown conversion contract.
- Bounded public processing requests, worker queue and execution; fixed upload cleanup and error handling.
- Improved logging hygiene, Redis retention defaults, deployment isolation and health endpoints.
- Neutral Compose naming, bilingual documentation and MPL-2.0 with retained third-party notices.
- Added automated test and CI coverage. Updated CoffeeScript, Express, Multer, js-yaml, i18next, its filesystem backend, Joi, Rimraf and Mocha. Local and Linux Node.js 22/24 builds, 48 tests on each runtime, both dependency security gates and Compose/Redis acceptance passed. Initial image scan found High findings; container remediation and rescan are pending.

Previous source baseline: 0.8.12. Earlier public license grants remain valid.
