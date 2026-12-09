<div align="center">

# Andruha API Gateway

Единая точка входа для HTTP API и WebSocket-подключений Andruha.

![NGINX](https://img.shields.io/badge/NGINX-009639?logo=nginx&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white)

</div>

---

## Назначение

- Направляет запросы входа, профилей, настроек, диалогов, сообщений и объектов в соответствующие сервисы. Подключения к `/ws` передаёт WebSocket Gateway.
- Заменяет клиентский заголовок `Authorization` значением из cookie `access_token`. JWT, сессии и права проверяют сервисы-получатели.
- Создаёт `X-Request-Id` на входе и передаёт его в сервис и клиенту, чтобы связать запрос с журналами.

## Локальная разработка

**Требования** — Docker и Docker Compose v2 для общего стенда.

### В составе Andruha

Запустите backend из корня Andruha и проверьте состояние шлюза. [Руководство по запуску](https://github.com/yemeal/andruha-messenger/blob/main/docs/local-development.md)

```bash
docker compose ps api-gateway
```

Адрес шлюза на хосте по умолчанию — `http://localhost:8080`. Порт меняется через `GATEWAY_PORT` в корневом `.env`. Имена внутренних сервисов разрешает Docker DNS.

### Шлюз отдельно

Из каталога сервиса соберите образ и запустите контейнер с отдельным портом на хосте.

```bash
docker buildx bake -f compose.build.yml --load --set api-gateway.tags=andruha/api-gateway:local api-gateway
docker run --rm -p 127.0.0.1:18080:8080 andruha/api-gateway:local
```

Для проксирования запросов добавьте `--network andruha-local` и подключите сервисы к той же сети с именами, которые использует `nginx.conf`. Проверки самого шлюза работают и без upstream-сервисов.

## Проверки

Сборка образа выполняет `nginx -t`. Для отдельно запущенного контейнера проверьте HTTP-ответы из второго терминала.

```bash
curl -fsS http://127.0.0.1:18080/health/live
curl -fsS http://127.0.0.1:18080/health/ready
```

Эти маршруты отражают состояние шлюза. Для проверки сквозных маршрутов запустите общий стенд. [CI сервиса](.github/workflows/ci.yml) проверяет сборку, health-маршруты, идентификатор запроса и JSON-ответ для неизвестного маршрута.

## Документация

- [Документация Andruha](https://github.com/yemeal/andruha-messenger/tree/main/docs)
- [Межсервисные контракты](https://github.com/yemeal/andruha-messenger/tree/main/contracts)
- [Маршруты NGINX](nginx.conf) · [Общие заголовки проксирования](proxy-common.conf)
