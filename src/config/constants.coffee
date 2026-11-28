# SPDX-License-Identifier: MPL-2.0
# Copyright (c) 2026 Flamy Studio
os = require 'os'

# Константы приложения

parseCsvEnv = (value) ->
  String(value or '')
    .split(',')
    .map((entry) -> entry.trim())
    .filter(Boolean)

parseIntEnv = (value, fallback) ->
  parsed = parseInt(value, 10)
  if Number.isFinite(parsed) and parsed > 0 then parsed else fallback

parseFloatEnv = (value, fallback, min = 0, max = 1) ->
  parsed = parseFloat(value)
  unless Number.isFinite(parsed)
    return fallback
  bounded = Math.min(max, Math.max(min, parsed))
  bounded

parseBooleanEnv = (value, fallback = true) ->
  return fallback unless value?
  normalized = String(value).trim().toLowerCase()
  return true if normalized in ['1', 'true', 'yes', 'on']
  return false if normalized in ['0', 'false', 'no', 'off']
  fallback

boundedInt = (name, fallback, min, max) ->
  raw = process.env[name]
  return fallback unless raw?
  unless /^\d+$/.test(raw) and Number.isSafeInteger(Number(raw)) and min <= Number(raw) <= max
    throw new Error("Invalid environment variable: #{name}")
  Number(raw)

defaultWorkerCount = Math.min(2, Math.max(1, os.availableParallelism() - 1))

module.exports =
  PORT: boundedInt('PORT', 3000, 1, 65535)
  NODE_ENV: process.env.NODE_ENV or 'development'

  RATE_LIMIT:
    WINDOW: boundedInt('RATE_LIMIT_WINDOW', 60000, 1000, 3600000)
    JSON_MAX: boundedInt('RATE_LIMIT_JSON_MAX', boundedInt('RATE_LIMIT_MAX', 100, 1, 100000), 1, 100000)
    UPLOAD_MAX: boundedInt('RATE_LIMIT_UPLOAD_MAX', 20, 1, 100000)

  FILES:
    MAX_SIZE: boundedInt('MAX_FILE_SIZE', 10485760, 1, 10485760)
    ALLOWED_EXTENSIONS: parseCsvEnv(process.env.ALLOWED_EXTENSIONS or '.md,.markdown').map((ext) -> ext.toLowerCase())
    UPLOAD_DIR: process.env.UPLOAD_DIR or require('path').join(os.tmpdir(), 'flamy-mark-uploads')

  LOGGING:
    LEVEL: process.env.LOG_LEVEL or 'info'
    DIR: process.env.LOG_DIR or './logs'

  PERF:
    ENABLED: parseBooleanEnv(process.env.PERF_LOG_ENABLED, false)
    SAMPLE_RATE: parseFloatEnv(process.env.PERF_SAMPLE_RATE, 0.05, 0, 1)
    SLOW_CLEAN_MS: parseIntEnv(process.env.PERF_SLOW_CLEAN_MS, 250)
    SLOW_JOB_MS: parseIntEnv(process.env.PERF_SLOW_JOB_MS, 400)

  I18N:
    DEFAULT_LANG: process.env.DEFAULT_LANG or 'en'
    SUPPORTED_LANGS: ['en', 'ru']
    LOCALES_DIR: './locales'

  SECURITY:
    API_CORS_ORIGINS: parseCsvEnv(process.env.API_CORS_ORIGINS)
    TRUST_PROXY_HOPS: boundedInt('TRUST_PROXY_HOPS', 0, 0, 5)

  SEO:
    SITE_URL: process.env.SITE_URL or 'https://example.invalid'

  WORKERS:
    ENABLED: parseBooleanEnv(process.env.WORKERS_ENABLED, true)
    MAX_WORKERS: boundedInt('WORKERS_MAX', defaultWorkerCount, 1, 8)
    QUEUE_LIMIT: boundedInt('WORKERS_QUEUE_LIMIT', 8, 1, 64)
    QUEUE_BYTES: boundedInt('WORKERS_QUEUE_BYTES', 20971520, 10485760, 67108864)
    JOB_TIMEOUT_MS: boundedInt('WORKERS_JOB_TIMEOUT_MS', 20000, 100, 120000)
    QUEUE_TIMEOUT_MS: boundedInt('WORKERS_QUEUE_TIMEOUT_MS', 5000, 100, 120000)

  REDIS:
    URL: process.env.REDIS_URL or 'redis://127.0.0.1:6379'
    KEY_PREFIX: process.env.REDIS_KEY_PREFIX or 'flamymark'

  RESULT_CACHE:
    TTL_SECONDS: boundedInt('RESULT_TTL_SECONDS', 1800, 1, 86400)
    PREVIEW_CHARS: boundedInt('RESULT_PREVIEW_CHARS', 200000, 1, 10485760)
    LARGE_THRESHOLD_CHARS: boundedInt('RESULT_LARGE_THRESHOLD_CHARS', 300000, 1, 10485760)

  LIMITS:
    MAX_ACTIVE_REQUESTS: boundedInt('MAX_ACTIVE_REQUESTS', 4, 1, 16)
    MAX_MARKDOWN_SIZE: 1048576  # 1 МБ текстового ввода
