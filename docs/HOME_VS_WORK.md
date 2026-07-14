# Home vs Work

| Topic | Work PC | Home / isolated lab |
|---|---|---|
| Safe trigger | **Required** — `03-lab-trigger-safe.ps1` | Optional |
| Mimikatz | **Forbidden** in this lab design | `04-lab-trigger-mimikatz.ps1 -IUnderstandThisIsHomeOnly` |
| Wazuh rule | **100003** (`soc-lab-trigger.exe`) | **100002** (`originalFileName=mimikatz.exe`) + 100003 |
| Defender exclusion | Do not add malware paths | Script may add exclusion under `lab-artifacts\mimikatz-home` |
| Goal | Prove pipeline E2E without malware | Prove PE `originalFileName` detection even if renamed to `mimisafe.exe` |

## Why two rules?

Work policy risk is real. Both rules share the same Shuffle webhook (`100002,100003` in `wazuh_manager.conf`), so the SOAR/TheHive/Telegram path is identical; only the endpoint signal changes.

## Safe trigger mechanics

1. Copies `C:\Windows\System32\whoami.exe` → `lab-artifacts\soc-lab-trigger.exe`
2. Executes it → Sysmon Event ID 1
3. Wazuh agent forwards Sysmon channel
4. Rule **100003** matches image path ending in `soc-lab-trigger.exe`
