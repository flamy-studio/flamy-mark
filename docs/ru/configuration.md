[English](../configuration.md) · [Оглавление](README.md)

# Конфигурация

Скопируйте `.env.example` в `.env`. `dotenv` читает его при прямом запуске; Compose передаёт только явно указанные переменные. Шаблон намеренно переопределяет Redis URL и trust hops. Критические целочисленные значения вне диапазона вызывают отказ запуска. Для boolean/perf сохранена прежняя fallback-семантика. Не все переменные автоматически попадают в контейнер.

| Переменная | По умолчанию | Назначение |
|---|---|---|
| `PORT / NODE_ENV` | 3000 / production (server) | HTTP-порт / режим |
| `RATE_LIMIT_WINDOW` | 60000 | Окно, мс |
| `RATE_LIMIT_MAX / RATE_LIMIT_JSON_MAX` | 100 / fallback 100 (Compose 60) | Лимит текстовых запросов |
| `RATE_LIMIT_UPLOAD_MAX` | 20 (Compose 10) | Лимит multipart |
| `MAX_ACTIVE_REQUESTS` | 4 (1–16) | Одновременные запросы конвертации |
| `MAX_FILE_SIZE` | 10485760 | Размер файла, максимум 10 МиБ |
| `ALLOWED_EXTENSIONS` | .md,.markdown | CSV расширений |
| `UPLOAD_DIR` | OS temp / flamy-mark-uploads | Закрытый временный каталог |
| `TRUST_PROXY_HOPS` | 0 (Compose 1) | Доверенные proxy hops; прямой режим 0 |
| `API_CORS_ORIGINS` | empty | CSV точных Origin; пустой = все |
| `SITE_URL` | https://example.invalid | Публичный canonical/OG URL |
| `DEFAULT_LANG` | en | en или ru |
| `WORKERS_ENABLED` | true | Воркеры; false только для доверенной диагностики |
| `WORKERS_MAX` | 1–2 automatic (Compose 1) | 1–8 воркеров; учитывать RAM |
| `WORKERS_QUEUE_LIMIT` | 8 | Количество ожидающих задач (1–64) |
| `WORKERS_QUEUE_BYTES` | 20971520 | Байты UTF-8 в очереди (10–64 МиБ) |
| `WORKERS_QUEUE_TIMEOUT_MS` | 5000 | Таймаут ожидания |
| `WORKERS_JOB_TIMEOUT_MS` | 20000 | Таймаут выполнения |
| `REDIS_URL` | redis://127.0.0.1:6379 | Redis endpoint; Compose redis:6379 |
| `REDIS_KEY_PREFIX` | flamymark | Префикс ключей |
| `RESULT_TTL_SECONDS` | 1800 | Хранение (1–86400 секунд) |
| `RESULT_PREVIEW_CHARS` | 200000 | Длина начального preview |
| `RESULT_LARGE_THRESHOLD_CHARS` | 300000 | Порог крупного результата |
| `LOG_LEVEL / LOG_DIR` | info / ./logs | Уровень Winston и каталог |
| `PERF_LOG_ENABLED / PERF_SAMPLE_RATE` | false / 0.05 | Телеметрия производительности |
| `PERF_SLOW_CLEAN_MS / PERF_SLOW_JOB_MS` | 250 / 400 | Пороги медленных операций, мс |
| `HTTP_BIND / HTTP_PORT` | 127.0.0.1 / 8080 | Только публикация Nginx в Compose |
