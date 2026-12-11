# Build Guide: Mac Compliance Check

The step-by-step guide I followed to build `mac_check.sh` from scratch in Terminal, one piece at a time. Claude wrote this guide for me, and I followed it, ran every step, and fixed the errors along the way.

Plan on about an hour.

## Step 1: Create the file

Open **Terminal** and run:

```bash
mkdir ~/scripts && cd ~/scripts
nano mac_check.sh
```

`nano` is a simple text editor that runs in Terminal. Type the first lines:

```bash
#!/bin/bash
echo "Mac compliance check for $(hostname)"
```

Save with **Control+O**, press **Enter**, then exit with **Control+X**. Run it:

```bash
bash mac_check.sh
```

You should see your Mac's name.

**Common mistake:** putting your computer's actual name inside `$( )`, like `$(Servs-Mac-Studio.local)`. `$( )` means "run this command and insert its result," so Bash tries to run a command with that name and reports `command not found`. Put the **command** `hostname` inside instead. That way the script shows the right name on any Mac.

### About host names

Macs have three names:

```bash
hostname                     # the network name, e.g. Servs-Mac-Studio.local
scutil --get ComputerName    # the friendly name in System Settings → General → About
scutil --get LocalHostName   # the name other devices see on the network
scutil --get HostName        # often blank unless IT sets it
```

Companies often standardize computer names through MDM (for example, a prefix plus the serial number) so devices are easy to find in inventory and audit reports.

## Step 2: Learn each command by hand first

Before putting commands in the script, run each one alone to see what it prints:

```bash
sw_vers -productVersion                                           # macOS version
fdesetup status                                                   # FileVault on/off
/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate  # firewall
spctl --status                                                    # Gatekeeper
dseditgroup -o checkmember -m "$USER" admin                       # am I an admin?
```

This is how real scripting works: **test the command manually, then automate it.** You need to see the real output before you can write the check that searches it.

## Step 3: Add your first check with if/else

Open the file again (`nano mac_check.sh`) and add:

```bash
if fdesetup status | grep -q "FileVault is On"; then
  echo "FileVault:  PASS"
else
  echo "FileVault:  FAIL"
fi
```

How it works: `fdesetup status` prints a line, `grep -q` searches it quietly for the phrase, and `if` decides PASS or FAIL.

## Step 4: Add the other checks the same way

Copy the pattern from Step 3 for:

- **Firewall:** search for `"State = [12]"` (state 1 or 2 means on).
  Don't search for the word `"enabled"`: the output "Firewall is **disabled**" contains "enabled", so a turned-off firewall would falsely pass.
- **Gatekeeper:** search for `"assessments enabled"`.
- **Admin rights:** search for `"^yes"`. This check is **reversed**: being an admin is a **FAIL** (least privilege).

## Step 5: Count the failures

Add `FAILS=0` near the top. In each failing branch, add `FAILS=$((FAILS + 1))`. At the end:

```bash
echo "Total failures: $FAILS"
```

## Step 6: Save results to a log (the audit evidence)

Add this as the **last line inside the script**:

```bash
echo "$(date '+%Y-%m-%d %H:%M'),$(hostname),$USER,$FAILS" >> compliance_log.csv
```

`>>` adds a line to the end of the file without overwriting it. Run the script twice, then view the log:

```bash
cat compliance_log.csv
```

**Common mistake:** a blank failure count in the log. This happens when the log line runs **outside** the script (for example, typed directly in Terminal) or above `FAILS=0`. Variables created inside a script only exist while the script runs. Keep the log line as the last line of the file.

**Tip:** add `set -u` right under `#!/bin/bash`. It makes Bash stop with an error whenever a variable is used before it is set, instead of silently writing a blank.

## Step 7: Test the fail case

Temporarily change a check so it **should** fail and confirm you get FAIL, then change it back. Then fix a real issue (for example, turn the firewall on in **System Settings → Network → Firewall**), run the script again, and confirm:

- the firewall check now shows **PASS**
- the total failures drop by one
- the log has a new line showing the fix

That before-and-after record is what "evidence collection" means in an audit: proof that an issue was found and fixed, with a date.

## Step 8: Compare and review

Compare your script with other versions or AI suggestions, and see what they do differently (for example, a reusable function that avoids repeating code). Use AI to help, but understand and test every line yourself before trusting it.

## If you get stuck

- **"Permission denied":** run it with `bash mac_check.sh`, not `./mac_check.sh`.
- **"command not found":** check spelling (commands are case-sensitive) and what's inside `$( )`.
- **A check always fails or always passes:** run that command alone (Step 2) and compare its real output with what your `grep` searches for.
- **A blank value in the log:** make sure the log line is the last line inside the script.
