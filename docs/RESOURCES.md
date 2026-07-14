# Resource budget (~16 GB Windows host)

Leave roughly **4 GB** for Windows + Docker Desktop overhead. Target for containers: **~10–11 GB**.

| Service | mem_limit | JVM / notes |
|---|---|---|
| wazuh.manager | 1536m | Manager + Filebeat |
| wazuh.indexer | 1280m | `OPENSEARCH_JAVA_OPTS=-Xms512m -Xmx512m` |
| wazuh.dashboard | 768m | UI |
| shuffle-opensearch | 1280m | `-Xms512m -Xmx512m` (official Shuffle defaults are much higher) |
| shuffle-backend | 768m | |
| shuffle-frontend | 256m | |
| shuffle-orborus | 256m | Spawns worker containers briefly |
| cassandra | 1280m | `MAX_HEAP_SIZE=512M` |
| thehive-elasticsearch | 1024m | `-Xms512m -Xmx512m` |
| thehive | 1280m | `-Xms768m -Xmx768m` |
| **Core total (approx)** | **~11 GB** | Tight on 16 GB |
| ollama (profile `ai`) | 2048m | Use `llama3.2:1b` / `phi3:mini` — **not** llama3.1 8B |

## Start / stop strategy

1. Bring **core** first: `.\scripts\windows\start-lab.ps1`
2. Wait until `docker compose ps` shows healthy/running (Cassandra can take 2–5 min)
3. Only then enable AI: `.\scripts\windows\start-lab.ps1 -WithAi`
4. If the host swaps heavily or containers OOM-kill:
   - Stop AI: `docker compose --profile ai stop ollama`
   - Contingency: pause TheHive stack and validate SOAR path first:
     ```powershell
     docker compose stop thehive cassandra thehive-elasticsearch
     ```
   - Re-enable TheHive after Shuffle+Telegram work

## Disk

First pull can use **15–25 GB** (Wazuh + Shuffle + Cassandra + ES + TheHive images). Keep free space on the drive that hosts WSL2 (`docker-desktop-data`).

## Observation commands

```powershell
docker stats --no-stream
docker compose ps
docker compose logs --tail=80 wazuh.manager
docker compose logs --tail=80 thehive
docker compose logs --tail=80 shuffle-backend
```

## Order of dependency

```
cassandra + thehive-elasticsearch + shuffle-opensearch + wazuh.indexer
        -> thehive / shuffle-backend / wazuh.manager
        -> wazuh.dashboard / shuffle-frontend / shuffle-orborus
        -> (optional) ollama
```
