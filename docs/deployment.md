[Русский](ru/deployment.md) · [Index](README.md)

# Deployment

## Docker Compose

Node 22 Alpine, Redis 7 Alpine and Nginx 1.30 Alpine are selected version lines, not immutable image digests. Pull current patch images and scan them before exposure. No external network or host directory is required.

```bash
cp .env.example .env
docker compose build --pull --no-cache
docker compose up -d --no-build --wait
docker compose ps
curl -f http://127.0.0.1:8080/readyz
```

Only Nginx publishes `HTTP_BIND:HTTP_PORT`. By default this is loopback:8080. For public use put a TLS reverse proxy in front of it; do not publish the app or Redis. Nginx overwrites X-Forwarded-For using the immediate peer. If another trusted ingress is in front, configure Nginx real-IP with explicit ingress addresses and ensure the ingress replaces or sanitizes forwarded headers. Otherwise rate limits will group clients by ingress IP. Do not blindly increase trust hops.

The app runs as UID/GID 1001 with read-only root filesystem, dropped capabilities, bounded `/tmp` and logs tmpfs. Redis has a memory limit and `volatile-ttl`; AOF/RDB are disabled. Results are intentionally lost on Redis restart. Container logs can outlive the app depending on driver retention; ingress logs are operator responsibility.

All three images are built locally. Their Dockerfiles refresh packages within the inherited Alpine release; npm/Yarn/Corepack are removed from the app runtime filesystem. npm remains available in the builder. Rebuild with `--pull --no-cache` and scan the resulting images before public exposure; cached builds do not guarantee current security patches.

## Direct development

Node 22.13+ or 24, npm 10+, and a local Redis for web results. From repository root: `npm ci --ignore-scripts`, `npm run build`, `npm start`. Use `npm run dev` for watch mode after an initial build. Configure `.env` for direct run; app port defaults to 3000. Keep direct runtime on a trusted host/firewall. `SITE_URL` sets canonical metadata, but static robots.txt/sitemap.xml still require editing on a public domain.

## Migration

This candidate intentionally renames Compose services to `app`, `redis`, `nginx` and networks to `backend`, `edge`. Existing internal DNS names and external network attachments are not migrated automatically. Adjust local ingress configuration; retain old stack until tested. Do not reuse old AOF volumes if expecting ephemeral results. Delete old data only under an explicit operator retention policy.
