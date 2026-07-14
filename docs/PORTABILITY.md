# Portability (Work ↔ Home Windows)

Goal: continue the same lab on another Windows machine with Docker Desktop + WSL2.

## Always versioned in Git

- `docker-compose.yml`
- `configs/**` (rules, TheHive conf, Wazuh manager conf templates)
- `scripts/**`
- `shuffle/workflow-soc-pipeline.json`
- `docs/**`

## Never commit (private transfer only)

- `.env` / `.env.backup` (VT key, Telegram token, TheHive API key, passwords)
- `configs/wazuh-docker/wazuh_indexer_ssl_certs/*.pem` (regenerable)
- `data/**` runtime databases
- `lab-artifacts/mimikatz*`

## Path A — Clean rebuild (recommended on 16 GB)

On the new PC:

1. Install Docker Desktop (WSL2) + Git
2. `git clone <your-remote> soc-automation-lab`
3. Copy `.env` privately (USB / password manager) or recreate from `.env.example`
4. `.\scripts\windows\start-lab.ps1` (generates new Wazuh certs)
5. Re-run Sysmon + Wazuh agent scripts
6. Recreate Shuffle workflow from `shuffle/workflow-soc-pipeline.json` + [SHUFFLE_CHECKLIST.md](SHUFFLE_CHECKLIST.md)
7. Recreate TheHive org `Dotcom` / users / API key
8. Work: safe trigger · Home: Mimikatz script

This loses historical alerts/cases but is the most reliable under low RAM.

## Path B — Volume export/import

On source PC:

```powershell
.\scripts\migrate\export-volumes.ps1
```

Copy the export folder + git repo to the destination (encrypt if it contains `.env.backup`).

On destination:

```powershell
git clone <remote>
# place export folder somewhere
.\scripts\migrate\import-volumes.ps1 -ExportDir "D:\path\to\export"
.\scripts\windows\start-lab.ps1 -SkipCerts   # only if certs were included; else regenerate
```

## Secrets checklist (fill on every machine)

- [ ] `VIRUSTOTAL_API_KEY`
- [ ] `TELEGRAM_BOT_TOKEN` / `TELEGRAM_CHAT_ID`
- [ ] TheHive SOAR API key (UI)
- [ ] `SHUFFLE_WEBHOOK_URL` + `05-set-shuffle-webhook.ps1`
- [ ] Shuffle admin password (if changed)

## Agent IP note

`WAZUH_MANAGER_HOST` should be `127.0.0.1` when Docker publishes ports on the same Windows host. If you move to a remote Docker host, set the LAN IP instead.
