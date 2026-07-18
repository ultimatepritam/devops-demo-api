# DevOps Demo API: Lesson 10

Flask and Redis example for the complete Docker and Compose practical.

## Run

```bash
docker compose up -d --build
docker compose ps
curl http://localhost:5000/health
curl http://localhost:5000/hello
curl http://localhost:5000/version
curl http://localhost:5000/visits
```

Stop while keeping Redis data:

```bash
docker compose down
```

Remove containers, network, and Redis data:

```bash
docker compose down -v
```

Use another host port when `5000` is busy:

```bash
API_PORT=5058 docker compose up -d
curl http://localhost:5058/health
```
