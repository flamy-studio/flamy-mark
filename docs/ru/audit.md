[English](../audit.md) · [Оглавление](README.md)

# Аудит исходников и приёмка — 28.11.2026

Baseline: переданный snapshot 0.8.12. Кандидат: 0.9.0. Старая Git-история и внутренние идентификаторы deployment не переносятся. Отчёт фиксирует первоначальный статический аудит, локальную и успешно завершённую Linux/Compose-приёмку. Первый скан образов выявил High; повторная приёмка после исправлений ожидается.

| Наблюдение | Изменение кандидата |
|---|---|
| Multer 2.1.0 затронут DoS advisories | требуется обновление до исправленной 2.x |
| Старый граф Express/qs/body-parser | обновление Express 4.x и аудит; сжатые тела отключены |
| Advisory js-yaml 4.1.1 | обновление в 4.x и проверка вложенных копий |
| Web preview и текст без rate limit | общий limiter до parser и admission bound |
| Утечка временных файлов при отказе | очистка callback/response, multipart limits, приватный каталог |
| Worker count/очередь/замыкания deadline | ограниченные defaults, байты, timeout ожидания, отдельная область dispatch |
| Ошибка parser до контекста, повторные поля | порядок middleware, проверка типов, общие ошибки |
| Bearer ID и имена файлов в логах | скрытие путей, имён файлов, no-store, no-referrer |
| Redis AOF сохранял временные данные | отключён persistence в шаблоне, описана миграция |
| npm start ссылался на dev-only cross-env | прямой запуск сборки; компиляция до тестов |
| Контекст Docker и внутренние сети | dockerignore, backend, loopback edge, tmpfs |
| Лицензия и notices | MPL-2.0, прежний MIT и сторонние notices; проверка происхождения ассетов |

Известные upstream references (не полный npm audit):
- https://github.com/advisories/GHSA-5528-5vmv-3xc2 (Multer 2.1.0 входит в диапазон)
- https://github.com/advisories/GHSA-q7qp-rjg7-q26m (Multer 2.5.0 patch baseline)
- https://github.com/advisories/GHSA-2883-xcg3-v3hh (js-yaml 4.3.2)
- https://github.com/advisories/GHSA-27R3-JXMH-P828 (body-parser 1.20.9)
- https://github.com/expressjs/express/releases (Express 4.22.3 / обновления qs)

В первоначальном архиве кандидата сохранялся исходный граф с синхронизированными version/license metadata. В ходе последующей локальной проверки граф обновлён средствами npm; результаты приведены ниже. Историческая инструкция не является актуальным руководством по установке. Статические frontend assets не входят в npm audit; их происхождение подтверждено отдельно при локальной приёмке. Полное отсутствие уязвимостей и окончательное лицензионное соответствие не заявляются.

Гейты: реальное разрешение npm и clean install; сборка CoffeeScript; unit/integration tests; полный и production npm audit; CI Node 22/24; Compose API + настоящий Redis результат/expiry; сканирование образов; проверка лицензий и секретов. Визуальную регрессию, нагрузочную и публичную ingress-приёмку отмечать отдельно. См. [безопасность](security.md).

## Исторические проверки при подготовке исходников

- YAML: Compose, CI, Dependabot, OpenAPI и обе локали — PASS.
- Согласованность деклараций зависимостей, version/license manifest и root lock — PASS (не установка зависимостей).
- Относительные ссылки документации и известные старые идентификаторы — PASS.
- `node --check` двух vendored JS, benchmark и трёх inline EJS-скриптов с заменой template expressions на placeholder — PASS (не реальный рендер шаблонов).
- `nginx -t` кандидата — PASS. Локальный HTTP stub с адаптированными bind/upstream: шесть assertions для доступности, сохранения URI/query, замены/удаления forwarded headers, передачи no-store и 413 — PASS. Docker DNS/runtime не проверены.
- Полная компиляция CoffeeScript, npm audit, функциональные тесты, сборка Docker, настоящий Redis, браузер и нагрузка — NOT RUN. DNS npm registry в окружении проверки недоступен. Нового разрешения lockfile не выполнялось.

## Историческая инструкция обновления зависимостей

Из корня проекта с Node 22/24 и актуальным npm:

```bash
npm install 'multer@^2.5.0' 'express@^4.22.3' 'js-yaml@^4.3.2' 'coffeescript@~2.7.1' --ignore-scripts
npm uninstall bytes remark remark-stringify uuid coffeelint sinon --ignore-scripts
npm audit fix --ignore-scripts
npm ci --ignore-scripts
npm test
npm audit --omit=dev
npm audit
```

Не использовать `--force`. Проверить оставшиеся транзитивные advisories, прежде всего body-parser, qs, path-to-regexp, вложенный js-yaml и dev glob/minimatch/brace-expansion. lucide-static оставить до сверки происхождения спрайта. Подтвердить версии и лицензии vendored-ассетов до публикации. Это предлагаемые команды, не результат их исполнения.

## Локальная приёмка — 28.11.2026

Основание: консольные журналы сопровождающего, Node 24.22.2 / npm 11.19.1.

- Компиляция CoffeeScript и CSS, 48/48 тестов: PASS, в том числе после обновления Mocha до 12.0.3 и миграции i18next.
- Production audit: известных уязвимостей нет; порог Moderate, код 0. Полный аудит с порогом High: код 0.
- Остаточные записи исключительно dev-графа: четыре Moderate, связанные с glob 13.0.7 (GHSA-3g3m-2fjr-6pw4) и minimatch 10.2.6 (GHSA-g3hv-75wg-m249) в Mocha/Nodemon. Без принудительного отката версий и несовместимых overrides.
- Подтверждённые версии: CoffeeScript 2.7.1, Express 4.22.3, Multer 2.5.0, js-yaml 4.3.2, Mocha 12.0.3, diff 9.0.0, serialize-javascript 7.1.4, Rimraf 6.1.4. i18next 26.x, файловый backend и Joi обновлены до успешного production audit.
- Чистая установка итогового lockfile на Node 24.22.2: PASS; повторно пройдены 48/48 тестов и оба security gate.
- Происхождение встроенных ассетов: 13/13 совпадений SHA-256 с оригинальными пакетами/релизами; сохранены исходные лицензии (см. [сторонние уведомления](../../licenses/README.md)).
## Linux и Compose-приёмка — 28.11.2026 (UTC)

Основание: [CI run 46200796538](https://github.com/flamy-studio/flamy-mark/actions/runs/46200796538), коммит `8c4ea013b3f21c4b956cc5d7fe776b316f374719`, полные журналы заданий, предоставленные сопровождающим.

| Проверка | Результат |
|---|---|
| Ubuntu 26.04.1 / Node.js 22.23.5 | 48/48 тестов; оба npm security gate пройдены |
| Ubuntu 26.04.1 / Node.js 24.22.3 | 48/48 тестов; оба npm security gate пройдены |
| Docker build и запуск Compose | PASS; app, Redis и Nginx healthy |
| HTTP smoke с реальным Redis | PASS; liveness, readiness, EN/RU, API, web-результат, скачивание и истечение TTL (5 с в тесте) |
| Изоляция runtime-зависимостей | PASS; восемь проверяемых dev-инструментов не разрешаются в контейнере app |
| npm prune --omit=dev | 231 проверенный пакет; 0 известных уязвимостей |
| Инвентаризация glob/minimatch | glob отсутствует; minimatch 5.1.9 через EJS/Jake/Filelist вне заявленного диапазона advisory |
| Полный dev-аудит | Четыре записи Moderate; High/Critical отсутствуют; согласованный гейт пройден |
| CVE-скан контейнерных образов | Первый скан выполнен в следующем запуске; см. ниже |
| Визуальная регрессия, нагрузка и публичная ingress-приёмка | NOT RUN |

Предупреждения `punycode` и `url.parse()` в setup-node относятся к инструментарию, а не к ошибкам тестов приложения. Образы собираются из изменяемых базовых тегов; результаты не сертифицируют будущие сборки или действующие инстансы.

Вердикт: LOCAL AND LINUX/COMPOSE ACCEPTANCE PASSED / IMAGE REMEDIATION AND RESCAN PENDING.

## Первый CVE-скан образов — 28.11.2026 (UTC)

Основание: [CI run 46201392091](https://github.com/flamy-studio/flamy-mark/actions/runs/46201392091), Trivy 0.76.2, отфильтрованный журнал сопровождающего.

| Image / category | Low | Medium | High | Critical | Total |
|---|---:|---:|---:|---:|---:|
| App / OS | 4 | 7 | 0 | 0 | 11 |
| App / JS | 1 | 12 | 10 | 0 | 23 |
| Redis | 6 | 7 | 2 | 0 | 15 |
| Nginx | 3 | 7 | 6 | 0 | 16 |
| Total | 14 | 33 | 18 | 0 | 65 |

Суммы отражают записи, а не уникальные CVE. Системные находки относятся к OpenSSL, zlib, libexpat и libxml2. JS-находки app согласуются с графом глобального npm; в отфильтрованном журнале нет путей целей, поэтому атрибуция предварительная. Исправления: обновление Alpine-пакетов во всех трёх образах и удаление неиспользуемых менеджеров пакетов из runtime-файловой системы app. Прикладные зависимости не меняются. Новый CI выводит пути целей Trivy и блокирует High/Critical после сканирования всех трёх образов. Пересборка и новые проверки ещё не выполнялись; первый скан был информационным.
