[English](../architecture.md) · [Оглавление](README.md)

# Архитектура

```mermaid
flowchart LR
 C[Браузер или API] --> N[Nginx]
 N --> A[Express / EJS]
 A --> W[Worker pool]
 W --> M[Remark и Rehype]
 A --> R[Redis TTL]
```

- `src/app.coffee`: middleware, лимиты входящих запросов, парсеры, маршруты и ошибки.
- `src/controllers/`: оркестрация Web/API без реализации алгоритма Markdown.
- `src/services/markdownCleaner.coffee`: AST → обычный текст. `markdownPreview.coffee`: HTML-preview.
- `src/services/workerPool.coffee` и `src/workers/`: изоляция CPU через worker_threads. Скомпилированный воркер находится в `dist/workers/markdownWorker.js` относительно корня.
- `src/services/resultStore.coffee`: JSON в Redis, UUIDv4 и TTL. API возвращает ответ напрямую; сохранение результата требуется web-конвертации.
- `views/`, `locales/`, `public/`: EJS, локализация EN/RU и локальные статические ассеты, без SPA-сборки.

До парсинга тела запроса на маршрутах конвертации создаётся контекст и применяются rate/admission limits. Очередь воркеров ограничена количеством, байтами UTF-8 и временем ожидания, активная задача имеет отдельный timeout. При истечении таймаута воркер завершается и заменяется, если пул работает. Это изоляция CPU-работы, а не песочница для произвольного кода: JavaScript пользователя не выполняется.

Docker использует внутреннюю сеть `backend` и отдельную `edge`. Публикуется только Nginx. В шаблоне отключено сохранение Redis на диск. Прямой запуск приложения возможен для разработки. См. [безопасность](security.md).
