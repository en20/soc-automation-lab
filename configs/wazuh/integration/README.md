# Wazuh ↔ Shuffle integration

The live integration block lives in:

`configs/wazuh-docker/wazuh_cluster/wazuh_manager.conf`

```xml
<integration>
  <name>shuffle</name>
  <hook_url>http://shuffle-backend:5001/api/v1/hooks/webhook_REPLACE_ME</hook_url>
  <rule_id>100002,100003</rule_id>
  <alert_format>json</alert_format>
</integration>
```

Update the URL with:

```powershell
# set SHUFFLE_WEBHOOK_URL in .env first
.\scripts\windows\05-set-shuffle-webhook.ps1
```

Custom detection rules are mounted from:

`configs/wazuh/rules/local_rules.xml`
