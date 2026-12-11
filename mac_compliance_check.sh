#!/bin/bash
# mac_compliance_check.sh
# Checks a Mac against basic security baselines and logs the results.
# Usage:  bash mac_compliance_check.sh
# Output: a PASS/FAIL report on screen, plus a line appended to compliance_log.csv

set -u  # stop if the script uses a variable that was never set

LOG_FILE="compliance_log.csv"
MIN_OS_MAJOR=15            # minimum macOS major version we accept (change as needed)
FAILS=0                    # counts failed checks

report() {                 # report "Check name" "PASS or FAIL" "details"
  printf "%-22s %-5s %s\n" "$1" "$2" "$3"
  if [ "$2" = "FAIL" ]; then FAILS=$((FAILS + 1)); fi
}

echo "=== Mac compliance check: $(hostname) ==="

# 1. Device identity
SERIAL=$(system_profiler SPHardwareDataType | awk -F': ' '/Serial Number/ {print $2}')
OS_VERSION=$(sw_vers -productVersion)
echo "Serial: $SERIAL   macOS: $OS_VERSION   User: $USER"
echo

# 2. macOS version is current enough
OS_MAJOR=${OS_VERSION%%.*}
if [ "$OS_MAJOR" -ge "$MIN_OS_MAJOR" ]; then
  report "macOS version" "PASS" "$OS_VERSION"
else
  report "macOS version" "FAIL" "$OS_VERSION is below $MIN_OS_MAJOR"
fi

# 3. Disk encryption (FileVault) is on
if fdesetup status | grep -q "FileVault is On"; then
  report "FileVault" "PASS" "Disk is encrypted"
else
  report "FileVault" "FAIL" "Disk is NOT encrypted"
fi

# 4. Firewall is on
if /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate | grep -q "State = [12]"; then
  report "Firewall" "PASS" "Enabled"
else
  report "Firewall" "FAIL" "Disabled"
fi

# 5. Gatekeeper (blocks unsigned apps) is on
if spctl --status 2>/dev/null | grep -q "assessments enabled"; then
  report "Gatekeeper" "PASS" "Enabled"
else
  report "Gatekeeper" "FAIL" "Disabled"
fi

# 6. Current user is NOT a local admin (least privilege)
if dseditgroup -o checkmember -m "$USER" admin | grep -q "^yes"; then
  report "Local admin" "FAIL" "$USER has admin rights"
else
  report "Local admin" "PASS" "$USER is a standard user"
fi

echo
if [ "$FAILS" -eq 0 ]; then
  STATUS="COMPLIANT"
else
  STATUS="NON-COMPLIANT ($FAILS issue(s))"
fi
echo "Result: $STATUS"

# 7. Append a line to the CSV log (this is the "audit evidence")
if [ ! -f "$LOG_FILE" ]; then
  echo "date,hostname,serial,macos,user,fails,status" > "$LOG_FILE"
fi
echo "$(date '+%Y-%m-%d %H:%M'),$(hostname),$SERIAL,$OS_VERSION,$USER,$FAILS,$STATUS" >> "$LOG_FILE"
echo "Logged to $LOG_FILE"
