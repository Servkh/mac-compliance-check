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

## How I built it, step by step

I built this in Terminal one piece at a time, with Claude guiding me through each step, testing as I went.

**1. Created the script file.** Made a `scripts` folder, opened a new file with `nano mac_check.sh`, and started with:

```bash
#!/bin/bash
echo "Mac compliance check for $(hostname)"
```

My first run failed with `command not found`: I had typed my computer's name inside `$( )` instead of the `hostname` command. `$( )` runs a command and inserts its result, so it has to contain the command, not the name. Using `$(hostname)` means the script shows the right name on any Mac.

**2. Ran every check by hand first.** Before automating anything, I ran each command on its own to see its real output:

```bash
sw_vers -productVersion                                           # 27.2.1
fdesetup status                                                   # FileVault is On.
/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate  # Firewall is disabled. (State = 0)
spctl --status                                                    # assessments enabled
dseditgroup -o checkmember -m "$USER" admin                       # yes servkh is a member of admin
```

This gave me a real test case: two checks should pass and two should fail.

**3. Turned each command into a PASS/FAIL check.** Each check pipes the command's output into `grep -q`, which searches it quietly, and `if` decides the result:

```bash
if fdesetup status | grep -q "FileVault is On"; then
  echo "FileVault:  PASS"
else
  echo "FileVault:  FAIL"; FAILS=$((FAILS + 1))
fi
```

The admin check is reversed: being an admin is a FAIL, because users should not have admin rights (least privilege).

**4. Caught a false pass in the firewall check.** The first version of the firewall check searched for the word "enabled". My real output said "Firewall is **disabled**", and "disabled" contains "enabled", so a turned-off firewall would have passed. I changed the check to match the exact state value instead:

```bash
grep -q "State = [12]"
```

**5. Counted the failures.** Added `FAILS=0` at the top, added `FAILS=$((FAILS + 1))` in each failing branch, and printed the total at the end. On my Mac the result was FileVault PASS, Firewall FAIL, Gatekeeper PASS, Admin FAIL, 2 failures, which matched what I expected from step 2.

**6. Logged each run as audit evidence.** Added a line that appends the date, computer name, user and failure count to a CSV file:

```bash
echo "$(date '+%Y-%m-%d %H:%M'),$(hostname),$USER,$FAILS" >> compliance_log.csv
```

The first log line came out with a blank failure count. I had run the log command directly in Terminal instead of inside the script, and the `FAILS` variable only exists while the script runs. I moved the line to the end of the script, and added `set -u` at the top so Bash stops with an error whenever a variable is used before it is set, instead of silently writing a blank.

**7. Tested pass and fail cases on a real machine.** Ran the script and confirmed the output and the log matched what I saw by hand. Turning the firewall on and running it again changes the firewall check to PASS and logs a new line with one failure, so the log shows the issue being found and then fixed.

## How it was built and tested

I wrote this with Claude as a helper and tested every check on a real Mac, including both pass and fail cases. Testing caught real bugs:

- **False pass on the firewall check.** An early version searched the output for the word "enabled", which also matches "dis**abled**", so a disabled firewall would have passed. The check now matches the exact state value (`State = 1` or `State = 2`).
- **Blank failure count in the log.** The log line had been run outside the script, where the `FAILS` variable does not exist. It now runs inside the script, and `set -u` makes Bash stop on any unset variable instead of silently writing a blank.

## In production

On a managed fleet, checks like these would run through the MDM, for example as Jamf extension attributes or a scheduled policy, so compliance is visible across every device and the results can feed audit evidence (for example, SOC 2).
