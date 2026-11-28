[Русский](ru/audit.md) · [Index](README.md)

# Source audit and acceptance — 2026-11-28

Baseline: provided source snapshot version 0.8.12. Release baseline: 0.9.0. No legacy Git history or private deployment identifiers are carried forward. This report records the initial static review, subsequent local and Linux/Compose acceptance, initial image findings and successful container remediation/rescan.

| Finding | Candidate change |
|---|---|
| Multer 2.1.0 affected by public DoS advisories | dependency update to patched 2.x required |
| Express/qs/body-parser old graph | update Express 4.x and audit; compressed bodies disabled |
| js-yaml 4.1.1 advisories | update within 4.x and inspect nested copies |
| Web preview and text conversion not rate limited | shared limiter before parsers and admission bound |
| Temporary file leak after rejected validation | callback/response cleanup, multipart bounds, private temp dir |
| Worker count/queue memory and deadline closure | bounded defaults, byte budget, wait timeout, per-job dispatch scope |
| Malformed parser errors before context and duplicate fields | reorder middleware; type-check and generic errors |
| Bearer IDs and filenames in logs | redact result paths, remove filenames, no-store, no-referrer |
| Redis AOF persisted temporary data | disable persistence in sample; document migration and residual retention |
| npm start referenced dev-only cross-env | start compiled server directly; compile before tests |
| Docker build context and private network naming | dockerignore, internal backend, loopback edge, ephemeral tmpfs |
| License mismatch and vendor notices missing | MPL-2.0 and previous MIT/third-party notices; verify exact asset provenance |
| Full-page conversion errors not displayed by index template | Render the escaped error fragment in the result zone |

Known upstream references (not an exhaustive npm audit):
- https://github.com/advisories/GHSA-5528-5vmv-3xc2 (Multer 2.1.0 in affected range)
- https://github.com/advisories/GHSA-q7qp-rjg7-q26m (Multer 2.5.0 patch baseline)
- https://github.com/advisories/GHSA-2883-xcg3-v3hh (js-yaml 4.3.2 patch)
- https://github.com/advisories/GHSA-27R3-JXMH-P828 (body-parser 1.20.9 patch)
- https://github.com/expressjs/express/releases (Express 4.22.3 / qs updates)

The initial candidate archive preserved the supplied dependency graph with synchronized root metadata. The subsequent local remediation used npm to resolve the new graph; see the results below. The historical handoff is not a current installation instruction. Static frontend assets are not covered by npm audit; their origins were verified separately during local acceptance. No full vulnerability or license clearance claimed.

Acceptance gates: actual npm resolution and clean install; CoffeeScript build; unit/integration tests; full and production npm audit; CI Node 22/24; Compose API + real Redis result/expiry; image vulnerability review; license/secret scan. Browser visual regression, load and public ingress acceptance must be reported separately. See [security](security.md).

## Historical checks performed during source review

- YAML parse: Compose, CI, Dependabot, OpenAPI and both locales — PASS.
- Manifest/lock root dependency declarations, version and license consistency — PASS (not dependency installation).
- Relative documentation links and known legacy identifier scan — PASS.
- `node --check` of two vendored JS files, benchmark and three inline EJS scripts after placeholder substitution — PASS (not actual template render).
- `nginx -t` against the candidate config — PASS. Local HTTP stub with adapted listen/upstream paths: six assertions for reachability, URI/query retention, forwarded header replacement/removal, no-store propagation and 413 response — PASS. Docker DNS/runtime not tested.
- Full CoffeeScript compilation, npm audit, functional tests, Docker build, live Redis, browser rendering and load test — NOT RUN. npm registry DNS resolution failed in the review environment. No npm lock resolution was performed.

## Historical dependency handoff

Run in the project root with Node 22/24 and a current npm:

```bash
npm install 'multer@^2.5.0' 'express@^4.22.3' 'js-yaml@^4.3.2' 'coffeescript@~2.7.1' --ignore-scripts
npm uninstall bytes remark remark-stringify uuid coffeelint sinon --ignore-scripts
npm audit fix --ignore-scripts
npm ci --ignore-scripts
npm test
npm audit --omit=dev
npm audit
```

Do not use `--force`. Inspect remaining transitive advisories, in particular body-parser, qs, path-to-regexp, nested js-yaml and dev glob/minimatch/brace-expansion. Keep lucide-static until the sprite origin is verified. Confirm vendored licenses and versions before public release. These are proposed update commands, not successful execution results.

## Local acceptance — 2026-11-28

Evidence: maintainer-provided PowerShell logs, Node 24.22.2 / npm 11.19.1.

- CoffeeScript and CSS build, 48/48 tests: PASS, including after Mocha 12.0.3 and i18next migration.
- Production audit: zero known vulnerabilities; Moderate gate exit 0. Full High gate exit 0.
- Remaining dev-only entries: four Moderate records related to glob 13.0.7 (GHSA-3g3m-2fjr-6pw4) and minimatch 10.2.6 (GHSA-g3hv-75wg-m249) under Mocha/Nodemon. No forced downgrades or incompatible overrides.
- Observed patched versions: CoffeeScript 2.7.1, Express 4.22.3, Multer 2.5.0, js-yaml 4.3.2, Mocha 12.0.3, diff 9.0.0, serialize-javascript 7.1.4, Rimraf 6.1.4. i18next 26.x, filesystem backend and Joi were updated before the successful production audit.
- Clean install of the final lockfile on Node 24.22.2: PASS; 48/48 tests and both security gates passed again.
- Bundled asset provenance: 13/13 SHA-256 matches against upstream packages/releases; original license notices retained (see [third-party notices](../licenses/README.md)).

## Linux and Compose acceptance — 2026-11-28 (UTC)

Evidence: [CI run 46200796538](https://github.com/flamy-studio/flamy-mark/actions/runs/46200796538), commit `8c4ea013b3f21c4b956cc5d7fe776b316f374719`, maintainer-provided full job logs.

| Check | Result |
|---|---|
| Ubuntu 26.04.1 / Node.js 22.23.5 | 48/48 tests; both npm security gates passed |
| Ubuntu 26.04.1 / Node.js 24.22.3 | 48/48 tests; both npm security gates passed |
| Docker build and Compose startup | PASS; app, Redis and Nginx healthy |
| HTTP smoke with real Redis | PASS; liveness, readiness, EN/RU, API, web result, download and expiry (test TTL 5 s) |
| Runtime dependency isolation | PASS; eight checked dev tools not resolvable in the app container |
| npm prune --omit=dev | 231 packages audited; 0 known vulnerabilities |
| Runtime glob/minimatch inventory | No glob; minimatch 5.1.9 via EJS/Jake/Filelist, outside the reported affected range |
| Full development audit | Four Moderate records; no High/Critical; agreed gate passed |
| Container image CVE review | Initial scan completed in subsequent run; see below |
| Browser visual regression, load and public ingress acceptance | NOT RUN |

The `punycode` and `url.parse()` deprecation warnings observed in setup-node are tooling warnings, not application test failures. The images are rebuilt from mutable base tags; this run does not certify future builds or live deployments.

Historical verdict for this run: local and Linux/Compose acceptance passed; image remediation was still pending. Superseded by the rescan below.

## Initial container vulnerability review — 2026-11-28 (UTC)

Evidence: [CI run 46201392091](https://github.com/flamy-studio/flamy-mark/actions/runs/46201392091), Trivy 0.76.2, maintainer-provided filtered log.

| Image / category | Low | Medium | High | Critical | Total |
|---|---:|---:|---:|---:|---:|
| App / OS | 4 | 7 | 0 | 0 | 11 |
| App / JS | 1 | 12 | 10 | 0 | 23 |
| Redis | 6 | 7 | 2 | 0 | 15 |
| Nginx | 3 | 7 | 6 | 0 | 16 |
| Total | 14 | 33 | 18 | 0 | 65 |

Counts are findings, not unique CVEs. OS findings involve OpenSSL, zlib, libexpat and libxml2. App JS findings are consistent with the bundled global npm graph; the filtered report did not preserve target paths, so attribution is provisional. Remediation: refresh Alpine packages in all three images and remove unused package managers from the app runtime filesystem. No application dependencies changed. New CI prints Trivy target paths and fails on any High/Critical finding after scanning all three images. The first report was informational only; its findings are superseded by the remediated image scan below.

## Container remediation acceptance — 2026-11-28 (UTC)

Evidence: [CI run 46202053770](https://github.com/flamy-studio/flamy-mark/actions/runs/46202053770), Docker job `141156262581`, commit `3905399`, maintainer-provided filtered log. Trivy 0.76.2; all three images rebuilt with current inherited Alpine packages and app runtime package managers removed.

| Image | Initial findings | Repeat findings (all severities) |
|---|---:|---:|
| App | 34 | 0 |
| Redis | 15 | 0 |
| Nginx | 16 | 0 |
| Total | 65 | 0 |

- Runtime dependency isolation: PASS; no checked development tools or package-manager commands in app runtime; minimatch 5.1.9 remains.
- Compose smoke with real Redis: PASS; liveness, readiness, EN/RU, API, web result, download, expiry.
- Container security gate: PASS; zero High/Critical and zero findings at any reported severity.
- Four Moderate development-graph npm entries remain from the verified npm audit; they are not findings in the scanned runtime images. Application source and lockfile were unchanged by container remediation.

**Acceptance verdict: RELEASE BASELINE ACCEPTED (automated scope).** Local and Linux test suites, npm gates, asset provenance, Compose and remediated runtime image scan passed in the recorded runs. The final documentation-only commit must pass CI before tagging. No browser visual regression, sustained load, full license compliance audit or live production ingress acceptance is claimed. Image results are point-in-time findings, not proof of the absence of all vulnerabilities; mutable base tags and package repositories can change future builds. Deleting package managers from the runtime filesystem does not erase inherited image layers.
