<p align="center"><img src="public/icons/flamy_mark.webp" width="96" alt="Flamy Mark"></p>

# Flamy Mark

**Markdown в чистый текст без лишней разметки.**

[English](README.md) · [Документация](docs/ru/README.md) · [Лицензия](LICENSE)

[![CI](https://github.com/flamy-studio/flamy-mark/actions/workflows/ci.yml/badge.svg)](https://github.com/flamy-studio/flamy-mark/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MPL--2.0-blue)](LICENSE)

Flamy Mark — самостоятельный инструмент [Flamy Studio](https://flamy.studio) для преобразования Markdown в читаемый обычный текст. Вставьте текст или загрузите Markdown-файл, выберите параметры очистки и скопируйте либо скачайте результат. Отдельная страница предпросмотра формирует санитизированный HTML. Тот же механизм конвертации доступен через HTTP API.

Инструмент подходит для переноса заметок, технической документации и материалов из Markdown-редакторов в системы, которым нужен plain text. Обработка выполняется на сервере, которым вы управляете; внешний hosted-сервис не требуется.

## Возможности

- Конвертация на основе AST с поддержкой CommonMark/GFM, а не только регулярных выражений.
- Настраиваемое удаление кода, таблиц, URL, упоминаний, хэштегов, эмодзи и символов замены; сохранение списков и нормализация пробелов.
- Интерфейс на русском и английском, загрузка файлов, копирование и экспорт TXT.
- Санитизированный HTML-preview, worker threads, ограниченные очереди и временные результаты в Redis.
- JSON и multipart API с OpenAPI.

## Быстрый запуск

Требуются Docker Engine и Compose v2. По умолчанию Nginx доступен только на loopback, приложение и Redis находятся во внутренней сети.

```bash
cp .env.example .env
docker compose build --pull --no-cache
docker compose up -d --no-build --wait
```

Откройте <http://localhost:8080/?lang=ru>. Настройка HTTPS ingress описана в [развёртывании](docs/ru/deployment.md), параметры лимитов — в [конфигурации](docs/ru/configuration.md). Не публикуйте напрямую приложение и Redis.

```bash
curl -X POST http://localhost:8080/api/v1/convert \
  -H 'Content-Type: application/json' \
  -d '{"markdown":"# Пример\n\n**Текст**","options":{"removeFormatting":true}}'
```

## Реализация

CoffeeScript 2 компилируется в JavaScript для Node.js 22/24. Интерфейс построен на Express, EJS, HTMX и Bulma, конвертация и предпросмотр — на Remark/Rehype. Redis хранит временные результаты, Nginx выполняет роль edge proxy. Учётные записи и внешний облачный сервис не требуются.

## Безопасность и конфиденциальность

Это не защищённое хранилище документов с авторизацией. Ссылки на результаты дают доступ до истечения TTL. Браузер сохраняет состояние формы в sessionStorage, внешние изображения предпросмотра могут обращаться к сторонним ресурсам. Журналы ingress и параметры Redis контролирует оператор. Перед публикацией инстанса прочитайте [модель безопасности](docs/ru/security.md).

## Статус выпуска

Версия 0.9.0 прошла локальную компиляцию, все 48 автоматизированных тестов и оба гейта безопасности зависимостей. Production npm audit не выявил известных уязвимостей; в dev-графе остаются четыре записи Moderate. Все 13 встроенных сторонних файлов побайтово совпадают с оригинальными релизами. Linux CI на Node.js 22/24 и Docker/Redis-приёмка пройдены. После усиления контейнерного слоя [Trivy 0.76.2 не выявил уязвимостей в образах App, Redis и Nginx](https://github.com/flamy-studio/flamy-mark/actions/runs/46202053770) 28.11.2026 (UTC). Результаты относятся к проверенным образам, а не к будущим сборкам или действующим инстансам. См. [аудит](docs/ru/audit.md).

## Лицензия

Исходный код Flamy Studio распространяется по [MPL-2.0](LICENSE). [Лицензии сторонних компонентов](licenses/README.md) сохраняются. Первоначальное уведомление MIT также сохранено.
