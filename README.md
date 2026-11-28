<p align="center"><img src="public/icons/flamy_mark.webp" width="96" alt="Flamy Mark"></p>

# Flamy Mark

**Markdown to plain text, without the formatting noise.**

[Русский](README.ru.md) · [Documentation](docs/README.md) · [License](LICENSE)

[![CI](https://github.com/flamy-studio/flamy-mark/actions/workflows/ci.yml/badge.svg)](https://github.com/flamy-studio/flamy-mark/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MPL--2.0-blue)](LICENSE)

Flamy Mark is a self-hosted utility by [Flamy Studio](https://flamy.studio) for turning Markdown documents into readable plain text. Paste text or upload a Markdown file, choose what to keep, and copy or download the result. A separate preview page renders Markdown to sanitized HTML. The same conversion engine is available through an HTTP API.

It is useful for moving content from notes, technical documentation, and Markdown-based editors into workflows that expect plain text. Processing happens on the server you deploy; no hosted service is required.

## Features

- AST-based conversion with CommonMark/GFM parsing, not regular-expression-only stripping.
- Optional removal of code, tables, URLs, mentions, hashtags, emoji and replacement characters; list preservation and whitespace normalization.
- English and Russian interface, file uploads, copy and TXT export.
- Sanitized HTML preview, worker-thread processing, bounded queues and temporary Redis results.
- JSON and multipart API with OpenAPI documentation.

## Quick start

Requires Docker Engine with Compose v2. The default deployment exposes Nginx on loopback only; the app and Redis stay on an internal network.

```bash
cp .env.example .env
docker compose build --pull --no-cache
docker compose up -d --no-build --wait
```

Open <http://localhost:8080/?lang=en>. See [deployment](docs/deployment.md) for external HTTPS ingress and [configuration](docs/configuration.md) for limits. Do not expose the app or Redis directly.

```bash
curl -X POST http://localhost:8080/api/v1/convert \
  -H 'Content-Type: application/json' \
  -d '{"markdown":"# Example\n\n**Plain text**","options":{"removeFormatting":true}}'
```

## Implementation

CoffeeScript 2 compiles to JavaScript on Node.js 22/24. Express, EJS, HTMX and Bulma serve the UI; Remark/Rehype implement Markdown conversion and preview. Redis holds temporary web results; Nginx is the edge proxy. No database account system or public cloud dependency is required.

## Privacy and security

This is not an authenticated document vault. Result URLs are bearer capabilities until expiry. The browser keeps form state in sessionStorage, preview images may contact remote origins, and operators control ingress logs and Redis configuration. Read [security](docs/security.md) before exposing an instance to the internet.

## Release status

Version 0.9.0 has passed local compilation, all 48 automated tests and both dependency security gates. The production npm audit reported zero known vulnerabilities; four Moderate development-graph entries remain. All 13 bundled third-party assets match their upstream releases byte-for-byte. Linux CI on Node.js 22/24 and Docker/Redis acceptance passed. After container hardening, [Trivy 0.76.2 reported zero findings across App, Redis and Nginx](https://github.com/flamy-studio/flamy-mark/actions/runs/46202053770) on 2026-11-28 UTC. Results apply to the scanned images, not future builds or live deployments. See [audit](docs/audit.md).

## License

[MPL-2.0](LICENSE) for Flamy Studio source. [Third-party notices](licenses/README.md) remain applicable. Earlier MIT notice is preserved.
