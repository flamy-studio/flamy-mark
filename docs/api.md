[Русский](ru/api.md) · [Index](README.md)

# HTTP API

`POST /api/v1/convert` accepts JSON or multipart. See [OpenAPI](../public/api/openapi.v1.yaml).

```json
{"markdown":"# Title\n\n**Body**","options":{"removeFormatting":true}}
```

`markdown` is required; unknown JSON/query/options fields are rejected. Options and defaults are in [Markdown pipeline](markdown-pipeline.md). JSON and URL-encoded parser limit: 2 MiB encoded body; Markdown field limit: 1,048,576 UTF-16 code units. Compressed request bodies are not accepted by those parsers.

```bash
curl -X POST http://localhost:8080/api/v1/convert \
  -F 'file=@README.md' -F 'options={"removeCode":true}'
```

Multipart accepts one file (`.md` or `.markdown` by default), optional JSON-string `options`. Max file 10 MiB (configurable downward), 16 fields, 17 parts, 2 MiB per field, 64-byte field names. File type is extension-based, not content detection. Nginx default total request limit is 12 MiB. Unsupported or malformed input is rejected; non-multipart API requests are validated as JSON-shaped bodies.

Response: `requestId`, `cleanText`, `wordCount`, `charCount`. Word count is whitespace-separated tokens; character count is JS UTF-16 length. `?export=true` returns a TXT attachment `cleaned.txt`. `X-Request-Id` is returned on dynamic responses; input ID must match `[A-Za-z0-9._-]{1,128}` or is replaced.

| Status | Meaning |
|---|---|
| 200 | conversion / download success |
| 400 | validation, malformed JSON or multipart limits |
| 403 | rejected CORS origin |
| 404 | unknown route or expired result |
| 413 | encoded request too large |
| 415 | unsupported encoding/media parser error |
| 422 | Markdown parsing error |
| 429 | rate limit |
| 500 | unexpected internal error |
| 503 | worker/admission/storage unavailable |

Errors from the app contain `error`, `code`, `message`, `requestId` and optional `details`. Nginx-generated errors are not guaranteed to follow the API envelope. Full parser input and internal exception details are not returned. API is unauthenticated and wildcard CORS is the default; configure `API_CORS_ORIGINS` for browser restrictions. Rate limits are shared with Web conversion/preview by request type, process-local, not distributed.

Web-only result routes: `GET /download/:id`, `GET /result/:id/full`; the latter returns `{cleanText}`. UUIDs are bearer capabilities, not account authorization. Dynamic responses use `Cache-Control: no-store`.
