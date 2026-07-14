# End-to-end validation

## Current blocker on this work machine

Docker Desktop is **not installed** yet (`docker` command missing). Live stack bring-up is blocked until you install it.

Static checks already done in-repo:

- Compose + configs + rules + scripts scaffolded
- PowerShell scripts parse cleanly
- Safe trigger path (rule 100003) documented; Mimikatz gated behind `-IUnderstandThisIsHomeOnly`

After Docker Desktop + WSL2 is installed, continue below.

## Work PC (safe path)

1. Docker Desktop running (WSL2)
2. `.\scripts\windows\start-lab.ps1`
3. Wait for containers: `docker compose ps`
4. Open dashboards:
   - https://localhost:443 (Wazuh) — accept self-signed cert — `admin` / `SecretPassword`
   - http://localhost:3001 (Shuffle)
   - http://localhost:9000 (TheHive)
5. Admin PowerShell:
   - `.\scripts\windows\01-install-sysmon.ps1`
   - `.\scripts\windows\02-install-wazuh-agent.ps1`
6. Confirm agent **Active** in Wazuh
7. Build Shuffle workflow ([SHUFFLE_CHECKLIST.md](SHUFFLE_CHECKLIST.md))
8. `.\scripts\windows\05-set-shuffle-webhook.ps1`
9. `.\scripts\windows\03-lab-trigger-safe.ps1`
10. Expect within 1–3 minutes:
    - Wazuh alert rule **100003**
    - Shuffle execution success
    - TheHive alert (if keyed)
    - Telegram message (if keyed)

### Pass criteria (work)

| Check | Pass |
|---|---|
| Sysmon64 Running | yes |
| Wazuh agent Active | yes |
| Rule 100003 fired | yes |
| Shuffle webhook received | yes |
| No Mimikatz on disk | yes |

## Home PC (Mimikatz originalFileName)

1. Same stack + agent as above
2. `.\scripts\windows\04-lab-trigger-mimikatz.ps1 -IUnderstandThisIsHomeOnly`
3. Expect rule **100002** even though process image is `mimisafe.exe`
4. Document screenshot of `originalFileName: mimikatz.exe` in Wazuh Discover if desired

### Pass criteria (home)

| Check | Pass |
|---|---|
| Rule 100002 fired on renamed binary | yes |
| Pipeline same as work from Shuffle onward | yes |

## AI branch (optional)

1. `.\scripts\windows\start-lab.ps1 -WithAi`
2. `.\scripts\windows\06-pull-ollama-model.ps1`
3. Trigger again → TheHive description contains AI triage bullets

## If something fails

| Symptom | Likely fix |
|---|---|
| Agent never enrolls | Ports 1514/1515 published; `WAZUH_MANAGER_HOST=127.0.0.1`; recreate manager |
| No Sysmon in Discover | Agent `ossec.conf` localfile; restart WazuhSvc |
| Webhook 404 | Update `SHUFFLE_WEBHOOK_URL` + run script 05 |
| TheHive down / OOM | See [RESOURCES.md](RESOURCES.md) — stop AI / restart Cassandra |
| Shuffle Opensearch permission | Delete `data/shuffle/opensearch` and recreate (lab only) |
