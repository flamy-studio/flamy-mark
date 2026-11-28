[English](../deployment.md) · [Оглавление](README.md)

# Развёртывание

## Docker Compose

Выбраны ветки Node 22 Alpine, Redis 7 Alpine и Nginx 1.30 Alpine, а не неизменяемые digest образов. Перед публикацией обновите patch-образы и просканируйте их. Внешняя сеть и каталоги хоста не требуются.

```bash
cp .env.example .env
docker compose build --pull --no-cache
docker compose up -d --no-build --wait
docker compose ps
curl -f http://127.0.0.1:8080/readyz
```

Только Nginx публикует `HTTP_BIND:HTTP_PORT`, по умолчанию loopback:8080. Для публичного доступа разместите перед ним TLS reverse proxy; не публикуйте app/Redis. Nginx перезаписывает X-Forwarded-For адресом непосредственного клиента. При дополнительном доверенном ingress настройте real-IP Nginx с явными адресами ingress и убедитесь, что он очищает входящие forwarded headers. Иначе лимит общий для клиентов этого ingress. Не увеличивайте trust hops вслепую.

Приложение работает от UID/GID 1001, с read-only rootfs, без capabilities, с ограниченными tmpfs для `/tmp` и логов. Redis ограничен по памяти, policy `volatile-ttl`, AOF/RDB выключены. При перезапуске Redis результаты теряются намеренно. Логи контейнеров могут сохраняться согласно политике logging driver, логи ingress контролирует оператор.

Все три образа собираются локально. Dockerfile обновляют пакеты в пределах унаследованной ветки Alpine; npm/Yarn/Corepack удаляются из runtime-файловой системы приложения, npm остаётся в builder. Перед публичным запуском пересоберите с `--pull --no-cache` и просканируйте итоговые образы; кэш сборки не гарантирует актуальность исправлений.

## Прямая разработка

Node 22.13+ или 24, npm 10+, локальный Redis для web-результатов. Из корня: `npm ci --ignore-scripts`, `npm run build`, `npm start`. После первичной сборки возможен `npm run dev`. Настройте `.env`; порт приложения 3000. Ограничьте прямой доступ сетевым экраном. `SITE_URL` задаёт canonical, но статические robots.txt/sitemap.xml нужно изменить для реального домена.

## Миграция

В версии 0.9.0 сервисы Compose переименованы в `app`, `redis`, `nginx`, сети — `backend`, `edge`. Прежние локальные DNS-имена и внешние сети автоматически не мигрируют. Настройте локальный ingress, сохраните старый стек до проверки. Не подключайте старые AOF volumes, если ожидаете временное хранение. Удаляйте старые данные только по явной политике retention.
