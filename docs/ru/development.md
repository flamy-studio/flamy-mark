[English](../development.md) · [Оглавление](README.md)

# Разработка и тестирование

```bash
npm ci --ignore-scripts
npm test
npm audit --omit=dev
npm audit
```

`npm test`, `test:unit`, `test:integration` сначала компилируют CoffeeScript и минимизируют CSS; тесты запускаются с двумя воркерами и явно останавливают пул. `npm run build` формирует `dist/` и `public/css/custom.min.css`. `npm start` запускает собранный сервер, `npm run dev` отслеживает изменения, `npm run lint` проверяет компиляцию (не стиль), `npm run clean` удаляет dist. `npm run perf:bench` — синтетический benchmark cleaner/worker (`PERF_LOOPS`, `PERF_BLOCKS`). Команды из корня.

Тесты охватывают параметры cleaner, lifecycle воркеров и параллельные результаты, JSON/multipart, языки, неправильный ввод, очистку загрузок, санитизацию preview и health/readiness. CI запускает Node 22 и 24, отдельный Compose job проверяет настоящий Nginx/app/Redis и TTL результата. См. `.github/workflows/ci.yml`. `tests/compose-smoke.py` использует `HTTP_PORT` и короткий `RESULT_TTL_SECONDS` для проверки expiry. Только на изолированном стенде.

Сохраняйте major-ветки CoffeeScript/Express, если нет advisory или конкретной несовместимости. Источник истины — npm lockfile. Предпочтительны целевые совместимые обновления; без `npm audit fix --force`. Vendored-ассеты проверяются отдельно. CI блокирует Moderate+ в production npm и High+ во всём npm-графе. Docker job сканирует три собранных runtime-образа через Trivy при push в main и ручном запуске (не при pull request), блокируя High/Critical. Перед развёртыванием оцените оставшиеся advisory и пересоберите свежие базовые образы. Dependabot предлагает немажорные плановые обновления; security alerts требуют проверки.

Локальные тесты и проверки на Linux с Node.js 22/24, оба гейта безопасности, Compose-приёмка и проверка изоляции runtime-зависимостей пройдены. См. [аудит](audit.md).
