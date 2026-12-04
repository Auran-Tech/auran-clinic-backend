# DevOps Baseline

## Runtime

The solution targets .NET 10 LTS. The repository pins SDK `10.0.400` and Microsoft framework packages to the current `10.0.11` servicing release.

## CI

GitHub Actions runs on pull requests and pushes to `main`:

1. Restore
2. Build Release
3. Test
4. Publish API

## Containers

`Dockerfile` builds and runs the API using official .NET 10 images.

`docker-compose.yml` provides the local MVP test stack:

- Frontend (Nginx, localhost port 4173)
- API (localhost port 5085)
- One-shot EF migration service
- SQL Server 2022

Copy `.env.example` to `.env` and set a strong local SQL Server password before running:

```bash
docker compose up -d --build
```

The frontend checkout must be beside this repository, or `AURAN_FRONTEND_PATH` must point to it. Compose starts SQL Server, applies migrations, then starts the API and frontend. Check `/health/ready` on port 5085 and `/login` on port 4173. The SQL and upload volumes persist across `docker compose down`; `docker compose down -v` deletes their local data.

Do not commit production secrets. Production connection strings, JWT keys, and other secrets must be provided by the deployment platform/environment.
