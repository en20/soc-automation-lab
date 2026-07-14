# Implementation status (work PC)

| Item | Status |
|---|---|
| Repo scaffold + Compose + memory limits | Done |
| Wazuh rules 100002/100003 + Shuffle integration stub | Done |
| Windows scripts (Sysmon, agent, safe/mimikatz, webhook, migrate) | Done |
| Docs (resources, portability, home/work, E2E, Shuffle) | Done |
| Live `docker compose up` | **Blocked** - Docker Desktop not installed on this machine |
| Live safe-trigger E2E | Pending Docker + agent scripts |
| Home Mimikatz E2E | Pending home machine |

Your next manual step: install Docker Desktop (WSL2), then run `.\scripts\windows\start-lab.ps1`.
