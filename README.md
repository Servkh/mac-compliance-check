# Mac Compliance Check

A small Bash script that checks a Mac against basic security baselines, counts failures, and logs each run to a CSV file as audit evidence.

## What it checks

| Check | Passes when |
|---|---|
| FileVault | Disk encryption is on |
| Firewall | The application firewall is on (state 1 or 2) |
| Gatekeeper | Gatekeeper is enabled, so untrusted apps are blocked |
| Local admin | The current user is a standard user, not an admin (least privilege) |

Each run prints PASS or FAIL for every check, the total number of failures, and appends a line to `compliance_log.csv`:

```
date,hostname,user,failures
2026-12-10 19:58,Servs-Mac-Studio.local,servkh,2
```

## Run it

```bash
bash mac_check.sh
cat compliance_log.csv
```

Example output:

```
Mac compliance check for Servs-Mac-Studio.local
FileVault:  PASS
Firewall:   FAIL
Gatekeeper: PASS
Admin:      FAIL (servkh is an admin)
Total failures: 2
Result logged to compliance_log.csv
```

## How it was built and tested

I wrote this with Claude as a helper and tested every check on a real Mac, including both pass and fail cases. Testing caught real bugs:

- **False pass on the firewall check.** An early version searched the output for the word "enabled", which also matches "dis**abled**", so a disabled firewall would have passed. The check now matches the exact state value (`State = 1` or `State = 2`).
- **Blank failure count in the log.** The log line had been run outside the script, where the `FAILS` variable does not exist. It now runs inside the script, and `set -u` makes Bash stop on any unset variable instead of silently writing a blank.

## In production

On a managed fleet, checks like these would run through the MDM, for example as Jamf extension attributes or a scheduled policy, so compliance is visible across every device and the results can feed audit evidence (for example, SOC 2).
