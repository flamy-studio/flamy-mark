[Русский](ru/operations.md) · [Index](README.md)

# Operations

`GET /healthz` is liveness; `GET /readyz` checks the Redis client ready state, not a full synthetic transaction. Web conversion needs Redis. API conversion does not store output but server startup currently waits for Redis. Offline command buffering is disabled; connection retries remain possible. Monitor response status, worker saturation and Redis memory, not only HTTP liveness.

Requests carry `X-Request-Id`. Standard application logs no longer include uploaded filenames or result IDs from normal access routes; malformed parser bodies and internal exceptions are not echoed. External Nginx/ingress error logs and user-provided request IDs can still carry sensitive metadata. Do not put secrets in request IDs or URLs. Winston writes console and rotated file logs; performance telemetry is optional. Result retrieval paths are bearer URLs and should be excluded from all external access logs.

SIGTERM/SIGINT close the HTTP listener, stop workers and quit Redis. A 15-second hard shutdown deadline exits nonzero if shutdown hangs. Unhandled rejection/exception exits nonzero for the supervisor to restart. Worker waiting and execution timers are separate; queue overflow/expiry returns 503. A timed-out worker is replaced, not reused. Resource limits are not a complete memory/CPU sandbox.

Redis default TTL 1800 seconds; large web results are truncated initially and fetched on demand. Memory pressure may evict results earlier. Redis restart loses results in the sample. Upgrade by deploying a separate stack and exercising API, both UI languages, preview, file conversion, result retrieval and expiry before switching ingress.
