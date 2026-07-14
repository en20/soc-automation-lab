# SOC Automation Lab

Dockerized Security Operations pipeline based on [new-project.md](new-project.md):

**Sysmon (Windows host) → Wazuh Agent → Wazuh Manager → Shuffle → VirusTotal → (optional Ollama) → TheHive → Telegram**

Designed for **~16 GB RAM** Windows hosts (Docker Desktop + WSL2), portable between work and home. **No Mimikatz on corporate PCs** — use the safe trigger at work.

---

## Where everything lives

| Path | What |
|---|---|
| [docker-compose.yml](docker-compose.yml) | Wazuh 4.10.4 + Shuffle + TheHive/Cassandra/ES + optional Ollama |
| [.env.example](.env.example) | Secrets template → copy to `.env` |
| [configs/wazuh/rules/local_rules.xml](configs/wazuh/rules/local_rules.xml) | Rules **100002** (Mimikatz) + **100003** (safe lab) |
| [configs/wazuh-docker/](configs/wazuh-docker/) | Official Wazuh Docker configs + TLS generator |
| [configs/thehive/application.conf](configs/thehive/application.conf) | TheHive DB/index/storage |
| [configs/sysmon/](configs/sysmon/) | Sysmon configs (SwiftOnSecurity download or minimal) |
| [scripts/windows/](scripts/windows/) | Start/stop lab, Sysmon, agent, triggers, webhook, Ollama |
| [scripts/migrate/](scripts/migrate/) | Export/import volumes for another PC |
| [shuffle/workflow-soc-pipeline.json](shuffle/workflow-soc-pipeline.json) | Workflow blueprint + variable map |
| [docs/](docs/) | Resources, portability, home vs work, E2E, Shuffle checklist |
| [new-project.md](new-project.md) | Original project walkthrough (images/spec) |

---

## What you must install first

1. **Docker Desktop for Windows** with **WSL2** backend  
   https://docs.docker.com/desktop/setup/install/windows-install/
2. Confirm in PowerShell: `docker compose version`
3. Free **~20 GB** disk for images

> This machine previously had Docker **not** installed. Until Desktop is running, `start-lab.ps1` will stop with a clear error.

---

## Quick start (work PC)

```powershell
cd c:\Users\enzo.lozano\soc-automation-lab
Copy-Item .env.example .env   # if not already created
# Edit .env later with VT / Telegram keys

.\scripts\windows\start-lab.ps1
```

Then (elevated PowerShell):

```powershell
.\scripts\windows\01-install-sysmon.ps1
.\scripts\windows\02-install-wazuh-agent.ps1
```

Dashboards:

| UI | URL | Default login |
|---|---|---|
| Wazuh | https://localhost:443 | admin / SecretPassword |
| Shuffle | http://localhost:3001 | admin / shuffleadmin |
| TheHive | http://localhost:9000 | first-run setup |

Follow [docs/SHUFFLE_CHECKLIST.md](docs/SHUFFLE_CHECKLIST.md), then:

```powershell
.\scripts\windows\05-set-shuffle-webhook.ps1
.\scripts\windows\03-lab-trigger-safe.ps1
```

Full validation checklist: [docs/E2E_VALIDATION.md](docs/E2E_VALIDATION.md)

---

## Home PC (Mimikatz)

Only on isolated/home machines:

```powershell
.\scripts\windows\04-lab-trigger-mimikatz.ps1 -IUnderstandThisIsHomeOnly
```

See [docs/HOME_VS_WORK.md](docs/HOME_VS_WORK.md).

---

## Optional AI triage (Ollama)

```powershell
.\scripts\windows\start-lab.ps1 -WithAi
.\scripts\windows\06-pull-ollama-model.ps1
```

Default model: `llama3.2:1b` (fits 16 GB better than `llama3.1`). Details: [docs/RESOURCES.md](docs/RESOURCES.md).

---

## Moving to another Windows machine

See [docs/PORTABILITY.md](docs/PORTABILITY.md). Short version: push this repo, copy `.env` privately, run `start-lab.ps1`, recreate Shuffle/TheHive secrets (or use migrate scripts).

---

## Stop lab

```powershell
.\scripts\windows\stop-lab.ps1
# wipe Wazuh named volumes (destructive):
.\scripts\windows\stop-lab.ps1 -RemoveVolumes
```

---

## Architecture

```
Windows Host                     Docker Desktop (WSL2)
┌─────────────────────┐          ┌──────────────────────────────────────┐
│ Sysmon64            │          │ wazuh.manager ◄── agent :1514/1515   │
│ Wazuh Agent         │─────────►│ wazuh.indexer / wazuh.dashboard :443 │
└─────────────────────┘          │ shuffle-* :3001 / :5001              │
                                 │ thehive :9000 + cassandra + ES       │
                                 │ ollama :11434 (profile ai)           │
                                 └──────────────────────────────────────┘
```

Webhook uses **docker DNS names** (`shuffle-backend`, `thehive`, `ollama`) — not the VMware IPs from `new-project.md`.
