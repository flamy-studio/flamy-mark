[English](../api.md) · [Оглавление](README.md)

# HTTP API

`POST /api/v1/convert` принимает JSON или multipart. См. [OpenAPI](../../public/api/openapi.v1.yaml).

```json
{"markdown":"# Заголовок\n\n**Текст**","options":{"removeFormatting":true}}
```

`markdown` обязателен; неизвестные поля JSON, query и options отклоняются. Параметры и defaults — в [Markdown pipeline](markdown-pipeline.md). Лимит JSON/urlencoded parser — 2 МиБ закодированного тела, поля Markdown — 1 048 576 UTF-16 code units. Сжатые тела этих запросов не принимаются.

```bash
curl -X POST http://localhost:8080/api/v1/convert \
  -F 'file=@README.md' -F 'options={"removeCode":true}'
```

Multipart принимает один файл (по умолчанию `.md`/`.markdown`) и необязательный `options` в виде JSON-строки. Максимум 10 МиБ на файл (можно уменьшить), 16 полей, 17 частей, 2 МиБ на поле, 64 байта на имя поля. Тип проверяется по расширению, не содержимому. Общий лимит Nginx — 12 МиБ. Неподдерживаемый или некорректный ввод отклоняется; non-multipart запрос валидируется как JSON-структура.

Ответ: `requestId`, `cleanText`, `wordCount`, `charCount`. Слова считаются по пробельным разделителям, символы — по длине UTF-16 строки JS. `?export=true` возвращает TXT `cleaned.txt`. Динамические ответы имеют `X-Request-Id`; входящий ID должен соответствовать `[A-Za-z0-9._-]{1,128}`, иначе заменяется.

| Статус | Значение |
|---|---|
| 200 | Успешная конвертация/скачивание |
| 400 | Валидация, неправильный JSON или multipart |
| 403 | Origin не разрешён CORS |
| 404 | Маршрут не найден или результат истёк |
| 413 | Тело запроса слишком большое |
| 415 | Неподдерживаемая кодировка/ошибка парсера |
| 422 | Ошибка парсинга Markdown |
| 429 | Rate limit |
| 500 | Необработанная внутренняя ошибка |
| 503 | Недоступность worker/admission/storage |

Ошибки приложения: `error`, `code`, `message`, `requestId`, опционально `details`. Ошибки самого Nginx не обязаны соответствовать этому контракту. Полный ввод и внутренние исключения не возвращаются. API без авторизации; CORS по умолчанию wildcard, `API_CORS_ORIGINS` ограничивает браузеры. Rate limit общий с Web-конвертацией и preview по типу запроса, локальный для процесса.

Web-маршруты результатов: `GET /download/:id`, `GET /result/:id/full` (JSON `{cleanText}`). UUID — bearer capability, не авторизация аккаунта. Динамические ответы имеют `Cache-Control: no-store`.
