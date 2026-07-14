# Shuffle + TheHive + VT + Telegram checklist

## 1. Shuffle first login
1. Open http://localhost:3001
2. Login: `admin` / `shuffleadmin` (from `.env`)
3. Create workflow from [workflow-soc-pipeline.json](../shuffle/workflow-soc-pipeline.json) guide (rebuild nodes if import fails)
4. Open the **Wazuh Alerts** webhook node → copy URL
5. Put docker-internal URL into `.env` as `SHUFFLE_WEBHOOK_URL`
6. Run `.\scripts\windows\05-set-shuffle-webhook.ps1`

## 2. VirusTotal
1. Create a free API key at https://www.virustotal.com/
2. Store in `.env` as `VIRUSTOTAL_API_KEY` (reference only)
3. Paste the same key into the VirusTotal app auth in Shuffle

## 3. TheHive org setup (from new-project.md)
1. Open http://localhost:9000 — complete first-run admin setup
2. Create organisation **Dotcom**
3. Users:
   - **SOAR** — service account → generate **API key** → paste into Shuffle TheHive node
   - **waylid** — analyst UI user
4. Confirm alerts appear under Alerts after a trigger

## 4. Telegram
1. Telegram → `@BotFather` → `/newbot` → save token → `TELEGRAM_BOT_TOKEN`
2. `@userinfobot` → Chat ID → `TELEGRAM_CHAT_ID`
3. Send any message to your bot once
4. Configure Telegram node in Shuffle

## 5. Optional Ollama node
1. `.\scripts\windows\start-lab.ps1 -WithAi`
2. `.\scripts\windows\06-pull-ollama-model.ps1`
3. Enable HTTP node URL `http://ollama:11434/api/generate`
4. If RAM pressure: remove/skip Ollama node and stop profile: `docker compose --profile ai stop ollama`
